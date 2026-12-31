#!/usr/bin/env bash
# Linux producers for the existing macos_metal and macos_window native jobs.
build_handoff_tool() {
    "$1/bootstrap/linux-x64/tower" "$1/$2.tower" --jobs 1 --library --emit object -o "$3.o"
    clang-19 "$3.o" -o "$3"
}

package_macos() (
set -euo pipefail
export LC_ALL=C
umask 022
# The handoff coordinator supplies its private directory of completed inputs.
prepared=$1
shift

die() { echo "$*" >&2; exit 2; }
usage='Usage: package-macos.sh {metal|window|bound-vertex} SOURCE_COMMIT NEW_STAGE [DISPLAY_COMMIT [--monitor-selection]]'
(( $# >= 3 && $# <= 5 )) || die "$usage"
mode=$1
revision=$2
display=${4-}
monitors=false
case $mode in
    metal|bound-vertex) (( $# == 3 )) || die "$usage" ;;
    window)
        if (( $# >= 4 )); then [[ -n $display ]] || die "$usage"; fi
        if (( $# == 5 )); then
            [[ $5 == --monitor-selection ]] || die "$usage"
            monitors=true
        fi ;;
    *) die "$usage" ;;
esac
[[ $(uname -sm) == 'Linux x86_64' ]] || die 'Requires a Linux x86_64 packaging worker'
repo=$(git rev-parse --show-toplevel)
tool_revision=dcd640ac37b163d1839406129ef1766ec4d32d09
bound_revision=bb8ff1d45efaa8ac37dc4dd78da8fc69dddaf80a
shallow=$(git -C "$repo" rev-parse --is-shallow-repository)
require_commit() {
    [[ $1 =~ ^[a-f0-9]{40}$ ]] || die "Expected a full commit ID: $1"
    if ! GIT_NO_LAZY_FETCH=1 git -C "$repo" cat-file -e "$1^{commit}" 2>/dev/null; then
        if [[ $shallow == true ]]; then
            git -C "$repo" fetch --no-tags --depth=1 --no-filter origin "$1"
        else
            git -C "$repo" fetch --no-tags origin "$1"
        fi
    fi
    [[ $(git -C "$repo" cat-file -t "$1") == commit ]] || die "Expected commit $1"
}
require_commit "$revision"
if [[ $display ]]; then require_commit "$display"; fi
if [[ $mode != metal ]]; then require_commit "$tool_revision"; fi
mkdir -- "$3"
stage=$(cd "$3" && pwd -P)
cd "$stage"

# upload-pack disables lazy fetches when the local parent is a partial clone.
# Materialize the requested tree there before serving a detached child.
if [[ $shallow == true && ! $prepared ]]; then
    build_handoff_tool "$repo" scaffolding/tools/handoff_objects "$stage/handoff_objects"
fi

# A shallow clone only transfers advertised refs. A pin fetched by object ID
# can exist solely in the parent's object store, so request that exact snapshot.
checkout() {
    if [[ $shallow == true ]]; then
        "${prepared:-$stage}/handoff_objects" "$repo" "$1^{tree}"
        git init --quiet "$2"
        git -C "$2" remote add origin "$repo"
        git -C "$2" fetch --quiet --no-tags --depth=1 origin "$1"
    else
        git clone --quiet --shared --no-checkout -- "$repo" "$2"
    fi
    git -C "$2" checkout --quiet --detach "$1"
    [[ $(git -C "$2" rev-parse HEAD) == "$1" ]] || die "Checkout mismatch for $2"
}
checkout "$revision" application
app=$stage/application
source=$app

pinned_deb() {
    local url=$1 hash=$2 dest=$3 filename=${1##*/}
    curl -fLsS --retry 2 --retry-all-errors -o "$filename" "$url"
    printf '%s  %s\n' "$hash" "$filename" | sha256sum -c -
    dpkg-deb -x "$filename" "$dest"
}
if [[ $mode == metal ]]; then
    artifact=metal-objects
    provenance=$app/bootstrap/development.json
    compiler_base=$(jq -er '.source_base_revision' "$provenance")
    compiler_hash=$(jq -er '.sha256' "$provenance")
    printf '%s  %s\n' "$compiler_hash" "$app/bootstrap/$(jq -er '.executable' "$provenance")" | sha256sum -c -
    payload=$app/build/metal-package
    pkg=libspirv-cross-c-shared0_2021.01.15+1.3.239.0-1_amd64.deb
    pinned_deb "https://deb.debian.org/debian/pool/main/s/spirv-cross/$pkg" \
        5896a7f64157a2c82892255edd47cd84b8493006e8aec5003c7c5631db37637b cross
    export CROSS_LIBDIR=$stage/cross/usr/lib/x86_64-linux-gnu
    opt_path=$(command -v opt-19) || die 'Install the LLVM 19 tools (missing opt-19)'
    opt_path=$(realpath "$opt_path")
    llvm_bin=${opt_path%/*}
    (cd "$app" && PATH="$llvm_bin:$PATH" scaffolding/tests/metal_frame/package.sh build/metal-package)
    (cd "$app" && sha256sum -c "$payload/inputs.sha256")
    for dir in "$payload" "$payload/window" "$payload/words"; do
        (cd "$dir" && sha256sum -c SHA256SUMS)
    done
    if [[ -f $app/scaffolding/tests/metal_frame/check_indexed.sh ]]; then
        for dir in "$payload" "$payload/indexed"; do
            printf '%s\n' "$revision" | cmp - "$dir/revision" || die "Expected Metal revision $revision in $dir/revision"
        done
        (cd "$payload/indexed" && sha256sum -c SHA256SUMS)
    fi
else
    if [[ $display ]]; then
        checkout "$display" display-release
        source=$stage/display-release
    fi
    if [[ $prepared && -d $prepared/sdk ]]; then
        sdk=$prepared/sdk
    else
        checkout "$tool_revision" tools
        pkg=7zip_22.01+really26.02+dfsg-0+deb12u1_amd64.deb
        pinned_deb "https://deb.debian.org/debian-security/pool/updates/main/7/7zip/$pkg" \
            5b72d419dc0fdaaf3765268e9b5edba6f545cd63f926d3c4d807fc3e33b86cdd extractor
        sdk=$stage/sdk
        PATH="$stage/extractor/usr/bin:$PATH" "$app/scaffolding/examples/macos_window/fetch_inputs.sh" "$sdk"
    fi
    export PATH="$sdk/bin:$PATH"
    payload=$stage/transport
    mkdir "$payload"
    example=$source/scaffolding/examples/macos_window
    package=$stage/package
    args=("$package" "$sdk/SDL3.framework" "$sdk/macOS" "$sdk/libSystem.tbd" "$sdk/notices")
    git -C "$source" rev-parse HEAD > "$payload/app-source.txt"
    # Application imports come from its selected tree. Language modules must
    # match the pinned compiler that consumes them. Keep both inputs explicit.
    pair_modules() {
        local application=$1 language=$2 destination=$3 name
        mkdir "$destination"
        ln -s "$application/scaffolding/"* "$destination/"
        for name in bedrock.tower foundation.tower foundation_syntax.tower tower.tower types.tower; do
            [[ -e $language/$name ]] || die "Missing compiler module $language/$name"
            ln -sfnT "$language/$name" "$destination/$name"
        done
        if [[ -d $language/types ]]; then ln -sfnT "$language/types" "$destination/types"; fi
    }
    if [[ $mode == bound-vertex ]]; then
        artifact=bound-vertex-macos-window
        compiler_revision=$bound_revision
        kit=$stage/bound-compiler
        mkdir "$kit"
        read -r digest archive < "$repo/distributions/handoffs/bound-vertex.sha256"
        archive=$app/$archive
        printf '%s  %s\n' "$digest" "$archive" | sha256sum -c -
        tar -xzf "$archive" -C "$kit"
        (cd "$kit" && sha256sum -c --quiet SHA256SUMS)
        # The verified bound-vertex archive retains its original executable name.
        export TOWERC=$kit/towerc
        export TOWER_WINDOW_MODULE_ROOT=$stage/modules
        pair_modules "$app" "$kit/share/tower" "$TOWER_WINDOW_MODULE_ROOT"
        (cd "$app" && "$example/package.sh" --bound-vertex "${args[@]}")
        cp "$package/Tower-Bound-Vertex-macOS-universal.tar.gz" "$package/slices/arm64/runtime.o" "$payload/"
        (cd "$app" && "$TOWERC" scaffolding/examples/macos_window/bound_vertex_observer.tower \
            --foundation "$TOWER_WINDOW_MODULE_ROOT/foundation.tower" --library --jobs 1 --emit object --target arm64-apple-macos11 \
            --depfile "$payload/observer.d" -o "$payload/observer.o")
        sha256sum "$TOWERC" > "$payload/compiler.sha256"
        echo "$compiler_revision" > "$payload/compiler-source.txt"
        (cd "$payload" && sha256sum ./*.gz ./*.o ./*.d ./*.txt compiler.sha256 > SHA256SUMS && sha256sum -c SHA256SUMS)
    else
        artifact=universal-macos-window
        compiler_revision=$tool_revision
        if [[ $prepared && -d $prepared/build/native ]]; then
            compiler_root=$prepared
        else
            # Bound vertex may have supplied only the SDK.
            [[ -d tools ]] || checkout "$tool_revision" tools
            unset TOWER_BOOTSTRAP_COMPILER
            export LLVM_CONFIG=llvm-config-19 TOWER_NATIVE_BUILD=$stage/native
            if [[ $prepared ]]; then
                (cd tools && "$prepared/handoff_objects" --window-compiler "$cache/window-compiler.tar" "$cache/window-compiler.tmp")
            else
                (cd tools && bash playground/scripts/build-native.sh)
            fi
            compiler_root=$stage/tools
        fi
        # Both prepared and fresh builds use the output name from tool_revision.
        export TOWERC=$compiler_root/build/native/towerc
        export TOWER_WINDOW_MODULE_ROOT=$stage/modules
        pair_modules "$source" "$compiler_root/build/native/share/tower" "$TOWER_WINDOW_MODULE_ROOT"
        "$example/package.sh" "${args[@]}"
        archive=Tower-Shader-Window-macOS-universal.tar.gz
        mv "$package/$archive" "$payload/"
        (cd "$compiler_root" && sha256sum build/native/towerc) > "$payload/compiler.sha256"
        echo "$compiler_revision" > "$payload/compiler-source.txt"
        slice=$package/slices/arm64
        # The historical display checkout uses its original package driver.
        grep -F -e "$TOWER_WINDOW_MODULE_ROOT/examples/tower_vulkan_window.tower" \
            -e "$source/scaffolding/examples/tower_vulkan_window.tower" "$slice/sample.o.d"
        geometry=$payload/geometry
        mkdir "$geometry"
        cp "$slice"/{sample.o,runtime.o,sample.o.d} "$package/bundle_entry.tower" "$geometry/"
        "$TOWERC" "$example/geometry_observer.tower" --library --emit object --jobs 1 --target arm64-apple-macos11 \
            --bedrock "$TOWER_WINDOW_MODULE_ROOT/bedrock.tower" --foundation "$TOWER_WINDOW_MODULE_ROOT/foundation.tower" -o "$geometry/observer.o"
        (cd "$geometry" && sha256sum ./*.o ./*.d ./*.tower > SHA256SUMS && sha256sum -c SHA256SUMS)
        { clang-19 --version; ld64.lld-19 --version; spirv-val --version; "$sdk/bin/rcodesign" --version; } > "$payload/build-tools.txt"
        (cd "$payload" && wc -c "$archive" && sha256sum "$archive" | tee archive.sha256)
        if [[ $display ]]; then
            pair_modules "$app" "$compiler_root/build/native/share/tower" "$stage/inventory-modules"
            "$TOWERC" "$app/scaffolding/examples/macos_window/display_inventory.tower" --library --emit object --jobs 1 \
                --target arm64-apple-macos11 --foundation "$stage/inventory-modules/foundation.tower" -o "$payload/inventory.o"
            (cd "$payload" && sha256sum inventory.o > inventory.sha256)
        fi
    fi
fi

# Publish receipts and the whole Actions payload together, only after success.
mkdir handoff.tmp
(cd "$payload" && find . -type f -print0 | sort -z | xargs -0 sha256sum) > handoff.tmp/files.sha256
tar --sort=name --mtime=@0 --numeric-owner --owner=0 --group=0 -C "$payload" -cf - . | gzip -n > "handoff.tmp/$artifact.tar.gz"
{
    echo "artifact=$artifact"
    echo "variant=$mode"
    echo "source=$revision"
    echo "app=${display:-$revision}"
    if [[ $mode == metal ]]; then
        echo "bootstrap_base=$compiler_base"
        echo "compiler_sha256=$compiler_hash"
        manifest=$(sha256sum "$provenance")
        echo "bootstrap_provenance_sha256=${manifest%% *}"
    else
        echo "compiler=$compiler_revision"
        echo "tools=$tool_revision"
    fi
    if [[ $display ]]; then echo "display=$display"; echo "monitor_selection=$monitors"; fi
} > handoff.tmp/revisions.txt
(cd handoff.tmp && sha256sum "$artifact.tar.gz" revisions.txt files.sha256 > SHA256SUMS)
mv handoff.tmp handoff
cat handoff/revisions.txt handoff/SHA256SUMS
)

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    package_macos '' "$@"
fi
