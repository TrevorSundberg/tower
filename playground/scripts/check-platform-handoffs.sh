#!/usr/bin/env bash
# The main release builds platform inputs after the fast native verdict. Keep
# each completed handoff at its producer revision for native consumers.
set -euo pipefail
cd "$(dirname "$0")/../.."
revision=$(git rev-parse --verify HEAD)
root=$PWD/build/platform-handoffs
mkdir -p "$root/$revision"
scratch=$(mktemp -d "$root/.package.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
source playground/scripts/stage-spirv-tools.sh
verify() (
    cd "$1"
    if [[ $2 == windows-tooling ]]; then
        sha256sum --strict --check --quiet "windows-tooling-inputs-$3.tar.gz.sha256"
    else
        grep -Fxq "source=$3" revisions.txt || { echo "Wrong source in $PWD" >&2; exit 1; }
        sha256sum --strict --check --quiet SHA256SUMS
    fi
)
variants=(windows-tooling metal window bound-vertex display)
if (( $# )); then variants=("$@"); fi
for variant in "${variants[@]}"; do
    case $variant in windows-tooling|metal|window|bound-vertex|display) ;; *) echo "Unknown handoff: $variant" >&2; exit 2 ;; esac
    previous=
    marker=$root/$variant.last
    if [[ -f $marker ]]; then previous=$(<"$marker"); fi
    dest=$root/$revision/$variant
    if [[ -d $dest ]]; then
        verify "$dest" "$variant" "$revision"
        continue
    fi
    # Only reuse a completed archive while all compiler, recipe and fixture
    # inputs are unchanged. Keep its actual source revision on the receipt.
    if (( $# == 0 )) && [[ $previous =~ ^[0-9a-f]{40}$ && -d $root/$previous/$variant ]] &&
        git merge-base --is-ancestor "$previous" "$revision" &&
        git diff --quiet "$previous" "$revision" -- scaffolding bootstrap cmake CMakeLists.txt distributions third_party .gitmodules playground/scripts .github/workflows/windows_tooling.yml internal.sh; then
        verify "$root/$previous/$variant" "$variant" "$previous"
        echo "Verified unchanged $variant inputs at $previous"
        continue
    fi
    stage_spirv_tools "$scratch/shader-tools" "$variant"
    stage=$scratch/$variant
    case $variant in
        windows-tooling) bash playground/scripts/package-windows-tooling.sh "$stage" ;;
        display) bash playground/scripts/package-macos.sh window "$revision" "$stage" b63a32f896a3dd8b9c00e6bf05b3751554fb891a --monitor-selection ;;
        *) bash playground/scripts/package-macos.sh "$variant" "$revision" "$stage" ;;
    esac
    verify "$stage/handoff" "$variant" "$revision"
    mv -T "$stage/handoff" "$dest"
    printf '%s\n' "$revision" > "$scratch/last"
    mv "$scratch/last" "$marker"
    rm -rf -- "$stage"
    echo "Completed $variant inputs at $dest"
done
