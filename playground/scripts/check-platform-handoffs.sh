#!/usr/bin/env bash
# Keep one completed Linux handoff per native consumer across build/ cleanup.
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
prepared=$scratch/window-inputs
mkdir -p "$prepared/build"

prepare_macos() (
    source playground/scripts/package-macos.sh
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

# internal.sh runs the editor gate separately, before native packaging.
shared_inputs=(scaffolding bootstrap cmake CMakeLists.txt third_party .gitmodules
               playground/scripts internal.sh ':(exclude)playground/scripts/check-language-ci.sh')
may_deepen=$(git rev-parse --is-shallow-repository)
has_ancestor() {
    git cat-file -e "$1^{commit}" 2>/dev/null && git merge-base --is-ancestor "$1" "$revision"
}
# A package depends only on its inputs. Digest their blobs at a revision so a
# qualification candidate beside the producer, or a shallow checkout, can reuse
# a package whose inputs are byte-identical without proving ancestry.
inputs_digest() {
    local rev=$1 paths=() excluded=() spec
    shift
    for spec in "$@"; do
        case $spec in
            ':(exclude)'*) excluded+=("${spec#:(exclude)}") ;;
            ':(literal)'*) paths+=("${spec#:(literal)}") ;;
            *) paths+=("$spec") ;;
        esac
    done
    git ls-tree -r --full-tree "$rev" -- "${paths[@]}" | awk -v skip="$(printf '%s\n' "${excluded[@]}")" '
        BEGIN { n = split(skip, list, "\n"); for (i = 1; i <= n; i++) if (list[i] != "") drop[list[i]] = 1 }
        { path = $0; sub(/^[^\t]*\t/, "", path); if (!(path in drop)) print }' | sha256sum | cut -c1-64
}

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
    saved=$cache/$variant.tar
    previous=
    saved_digest=
    producer=$revision
    digest=$(inputs_digest "$revision" "${inputs[@]}")
    # Concurrent checkouts share this cache. Keep each input digest's package
    # for a week beside the latest one so they stop replacing each other.
    keyed=$cache/by-input/$variant-$digest.tar
    mkdir -p "$cache/by-input"
    find "$cache/by-input" -name '*.tar' -mtime +7 -delete
    if [[ -f $keyed && ! -f $saved ]]; then saved=$keyed; fi
    if [[ -f $keyed ]] && (( $# == 0 )) && [[ ! -d $root/$revision/$variant ]]; then
        keyed_digest=$(tar --occurrence=1 -xOf "$keyed" "$variant.inputs" 2>/dev/null || true)
        if [[ $keyed_digest == "$digest" ]]; then saved=$keyed; fi
    fi
    if [[ -f $saved ]]; then
        previous=$(tar --occurrence=1 -xOf "$saved" "$variant.last")
        [[ $previous =~ ^[0-9a-f]{40}$ ]] || { echo "Invalid producer in $saved" >&2; exit 1; }
        saved_digest=$(tar --occurrence=1 -xOf "$saved" "$variant.inputs" 2>/dev/null || true)
        if (( $# == 0 )) && [[ ! -d $root/$revision/$variant && $previous != "$revision" && $saved_digest == "$digest" ]]; then
            producer=$previous
        elif (( $# == 0 )) && [[ ! -d $root/$revision/$variant && $previous != "$revision" ]]; then
            # A depth-one checkout cannot establish ancestry across builds.
            # Fetch recent history once, and build at HEAD if still unproven.
            if [[ $may_deepen == true ]] && ! has_ancestor "$previous"; then
                git fetch --no-tags --deepen=64 origin "$revision"
                may_deepen=false
            fi
            if has_ancestor "$previous"; then
                if git diff --quiet --ignore-submodules=none "$previous" "$revision" -- "${inputs[@]}"; then
                    producer=$previous
                else
                    status=$?
                    (( status == 1 )) || exit "$status"
                fi
            fi
        fi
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
    printf '%s\n' "$digest" > "$scratch/$variant.inputs"
    if [[ $producer != "$previous" || $saved_digest != "$digest" ]]; then
        # A killed writer leaves at most one partial file. The last successful
        # package stays readable until rename commits its replacement.
        tar_flags=()
        if [[ $variant == metal ]]; then
            tar_flags=(--sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner --mode=u=rwX,go=rX)
        fi
        # A previous interruption can leave the staging name linked to a published tar.
        rm -f -- "$cache/incoming.tar" "$cache/by-input/incoming.tmp"
        tar "${tar_flags[@]}" -cf "$cache/incoming.tar" -C "$scratch" "$variant.last" "$variant.inputs" -C "$root" "$producer/$variant"
        ln -f "$cache/incoming.tar" "$cache/by-input/incoming.tmp"
        mv -T "$cache/by-input/incoming.tmp" "$keyed"
        mv -T "$cache/incoming.tar" "$cache/$variant.tar"
    fi
    if [[ ! -f $root/$variant.last ]] || ! cmp -s "$scratch/$variant.last" "$root/$variant.last"; then
        mv -T "$scratch/$variant.last" "$root/$variant.last"
    fi
    echo "Verified $variant inputs at $dest"
done
