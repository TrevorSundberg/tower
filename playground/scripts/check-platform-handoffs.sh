#!/usr/bin/env bash
# Keep a bounded set of verified handoffs across alternating release revisions.
set -euo pipefail
cd "$(dirname "$0")/../.."
revision=$(git rev-parse --verify HEAD)
root=$PWD/build/platform-handoffs
cache=${XDG_CACHE_HOME:-$HOME/.cache}/tower/platform-handoffs
mkdir -p "$cache" "$root"
# Readers, producers and retries share the lock, including across checkouts.
exec 9<"$cache"
flock -x 9
scratch=$(mktemp -d "$root/.package.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
source playground/scripts/stage-spirv-tools.sh
source playground/scripts/package-macos.sh
prepared=$scratch/window-inputs
mkdir -p "$prepared/build"
build_handoff_tool "$PWD" scaffolding/tools/handoff_objects "$prepared/handoff_objects"
build_handoff_tool "$PWD" tests/handoff_objects "$scratch/check-handoff"
# The proof, language and serial recorder checks have private runners.
# The opcode harness rebuilds its own inputs for native and Wasm.
# Keep the compiler, shared libraries, driver and example sources in the digest.
shared_inputs=(scaffolding bootstrap cmake CMakeLists.txt third_party .gitmodules
               ':(exclude)scaffolding/benchmarks'
               ':(exclude)cmake/TowerLeanAudit.cmake'
               ':(exclude)cmake/TowerProofTests.cmake'
               ':(exclude)cmake/TowerLanguageTestSuite.cmake'
               ':(exclude)cmake/TowerLanguageTests.cmake.in'
               ':(exclude)scaffolding/tests/selected_test_count.tower'
               ':(exclude)scaffolding/tests/backend_source_test.tower'
               ':(exclude)scaffolding/host/native_opcode_serial.tower'
               ':(exclude)scaffolding/tests/native_opcodes/README.md'
               ':(exclude)scaffolding/tests/native_opcodes/retained_frontend.md'
               ':(exclude)scaffolding/tests/native_opcodes/retained_frontend.tower'
               ':(exclude)scaffolding/tests/native_opcodes/compiler_splices.tower'
               ':(exclude)scaffolding/tests/native_opcodes/isolated_heap.tower'
               ':(exclude)scaffolding/tests/native_opcodes/recursive_slots.tower'
               ':(exclude)scaffolding/tests/native_opcodes/serial_callbacks.tower'
               ':(exclude)scaffolding/tests/native_opcodes/serial_preview.tower'
               ':(exclude)scaffolding/tests/native_opcodes/serial_receipt.tower'
               ':(exclude)scaffolding/tests/flexbox/component_suite.tower'
               ':(exclude)scaffolding/tests/flexbox/layout_suite.tower'
               ':(exclude)scaffolding/tests/flexbox/sizing_suite.tower'
               ':(exclude)scaffolding/tests/flexbox/style_suite.tower'
               ':(exclude)scaffolding/examples/proofs/README.md'
               ':(exclude)scaffolding/tests/proof_check.tower'
               ':(exclude)scaffolding/tests/proof_loan_rules.tower'
               ':(exclude,glob)scaffolding/tests/proof_lean_*.tower'
               playground/scripts ':(exclude)playground/scripts/check-language-ci.sh')
mkdir "$scratch/partial-clone"
(cd "$scratch/partial-clone" && "$scratch/check-handoff" "$prepared/handoff_objects" "${shared_inputs[@]}")

prepare_macos() (
    package_macos "$prepared" "$@"
)

verify() (
    cd "$1"
    case $2 in
        windows-tooling) archive=windows-tooling-inputs-$3.tar.gz ;;
        metal) archive=metal-objects.tar.gz ;;
        bound-vertex) archive=bound-vertex-macos-window.tar.gz ;;
        window|display) archive=universal-macos-window.tar.gz ;;
    esac
    if [[ $2 == windows-tooling ]]; then
        sha256sum "$archive" | cmp - "$archive.sha256" || { echo "Invalid archive checksum in $PWD" >&2; exit 1; }
    else
        grep -Fxq "source=$3" revisions.txt || { echo "Wrong source in $PWD" >&2; exit 1; }
        sha256sum "$archive" revisions.txt files.sha256 | cmp - SHA256SUMS || { echo "Invalid handoff checksums in $PWD" >&2; exit 1; }
    fi
    mkdir "$scratch/members"
    tar -xzf "$archive" -C "$scratch/members"
    manifest=$PWD/files.sha256
    cd "$scratch/members"
    if [[ $2 == windows-tooling ]]; then
        printf '%s\n' "$3" | cmp - source-revision
        manifest=SHA256SUMS
    fi
    sha256sum --strict --check --quiet "$manifest"
    cd "$scratch"
    rm -r members
)

empty_tree=$(git hash-object -t tree /dev/null)
variants=(windows-tooling metal window bound-vertex display)
if (( $# )); then variants=("$@"); fi
for variant in "${variants[@]}"; do
    inputs=("${shared_inputs[@]}")
    case $variant in
        windows-tooling)
            inputs+=(.github/workflows/windows_tooling.yml ':(exclude)playground/scripts/package-macos.sh') ;;
        metal|window|bound-vertex|display)
            # The Windows producer uses the C differential driver wrapper and D3D12 clear test.
            inputs+=(':(exclude)playground/scripts/package-windows-tooling.sh'
                     ':(exclude)playground/scripts/c-backend-compiler.sh'
                     ':(exclude)scaffolding/tests/d3d12/clear.tower') ;;
        *) echo "Unknown handoff: $variant" >&2; exit 2 ;;
    esac
    case $variant in
        metal|bound-vertex)
            pin=distributions/handoffs/$variant.sha256
            read -r _ archive < "$pin"
            inputs+=("$pin" ":(literal)$archive") ;;
    esac
    # Cache the exact tree entries that can affect this package. This remains
    # comparable when pre-commit creates a fresh synthetic candidate commit
    # whose parent differs from the prior candidate only by excluded files.
    git diff --quiet --ignore-submodules=none "$revision" -- "${inputs[@]}" || {
        echo "Cannot identify $variant package inputs from a modified checkout" >&2
        exit 1
    }
    input_digest=$(git diff-tree -r --raw -z --no-abbrev --no-renames --ignore-submodules=none \
        "$empty_tree" "$revision" -- "${inputs[@]}" | sha256sum | awk '{print $1}')
    saved=$("$prepared/handoff_objects" --slot "$variant.inputs" "$input_digest" "$cache/$variant"{,.2,.3}.tar)
    previous=
    previous_digest=
    if [[ -f $saved ]]; then
        previous=$(tar --occurrence=1 -xOf "$saved" "$variant.last")
        [[ $previous =~ ^[0-9a-f]{40}$ ]] || { echo "Invalid producer in $saved" >&2; exit 1; }
        previous_digest=$(tar --occurrence=1 -xOf "$saved" "$variant.inputs" 2>/dev/null || true)
    fi
    producer=$revision
    if (( $# == 0 )) && [[ ! -d $root/$revision/$variant && $previous_digest == "$input_digest" ]]; then
        producer=$previous
    fi

    dest=$root/$producer/$variant
    stage=$scratch/$variant
    if [[ -d $dest ]]; then
        verify "$dest" "$variant" "$producer"
    else
        if [[ $producer == "$previous" ]]; then
            echo "Restoring $variant inputs from $producer"
            tar -xf "$saved" -C "$scratch" "$producer/$variant"
            package=$scratch/$producer/$variant
        else
            echo "Preparing $variant inputs at $revision"
            stage_spirv_tools "$scratch/shader-tools" "$variant"
            case $variant in
                windows-tooling) bash playground/scripts/package-windows-tooling.sh "$stage" ;;
                display) prepare_macos window "$revision" "$stage" b63a32f896a3dd8b9c00e6bf05b3751554fb891a --monitor-selection ;;
                *) prepare_macos "$variant" "$revision" "$stage" ;;
            esac
            package=$stage/handoff
        fi
        verify "$package" "$variant" "$producer"
        # Only a successful producer can contribute inputs to later variants.
        # Keep the compiler with its installed resources. Discard the build
        # tree and application checkout with the rest of the private stage.
        case $variant in
            window|display|bound-vertex)
                if [[ -d $stage/sdk ]]; then mv -T "$stage/sdk" "$prepared/sdk"; fi
                if [[ -d $stage/tools/build/native ]]; then
                    mv -T "$stage/tools/build/native" "$prepared/build/native"
                fi ;;
        esac
        mkdir -p "$root/$producer"
        mv -T "$package" "$dest"
        rm -rf -- "$stage"
    fi
    printf '%s\n' "$producer" > "$scratch/$variant.last"
    printf '%s\n' "$input_digest" > "$scratch/$variant.inputs"
    if [[ $producer != "$previous" || $input_digest != "$previous_digest" ]]; then
        # A killed writer leaves at most one partial file. The last successful
        # package stays readable until rename commits its replacement.
        tar_flags=()
        if [[ $variant == metal ]]; then
            tar_flags=(--sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner --mode=u=rwX,go=rX)
        fi
        tar "${tar_flags[@]}" -cf "$cache/incoming.tar" -C "$scratch" "$variant.last" "$variant.inputs" -C "$root" "$producer/$variant"
        mv -T "$cache/incoming.tar" "$saved"
    fi
    if [[ ! -f $root/$variant.last ]] || ! cmp -s "$scratch/$variant.last" "$root/$variant.last"; then
        mv -T "$scratch/$variant.last" "$root/$variant.last"
    fi
    echo "Verified $variant inputs at $dest"
done
