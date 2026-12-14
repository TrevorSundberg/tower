#!/usr/bin/env bash
# Package one clean checkout using Debian LLVM 19, MinGW-w64 and the pinned Windows tools.
set -euo pipefail
if (( $# != 2 )); then echo "usage: bash package.sh SPIRV-TOOLS-INSTALL.zip NEW-KIT.zip" >&2; exit 2; fi
tools=$(realpath -e "$1")
out=$(realpath -m "$2")
recipe=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(git -C "$recipe" rev-parse --show-toplevel)
ref=$root/distributions/tower-shader-tools-b1d8f215.tar.gz
revision=$(git -C "$root" rev-parse HEAD)
git -C "$root" diff --quiet HEAD -- scaffolding bootstrap || { echo "Commit the build inputs first" >&2; exit 1; }
printf '%s  %s\n' 248de1cbae919057e0177b7dfd355b235b73110da14a2ee38d1636d1c343fb26 "$ref" \
    9aed9d70fbfbf72283f3075a58c7cc9880b7ed38267e24afaca1b3413223b2b3 "$tools" | sha256sum -c -
(cd "$root/bootstrap/linux-x64" && sha256sum -c --quiet SHA256SUMS)
stage=$(mktemp -d -- "$(dirname -- "$out")/.shader-kit.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
mkdir "$stage/build" "$stage/reference"
make -C "$stage/build" -f "$recipe/compiler.mk" -j"${TOWER_BUILD_JOBS:-2}"
tar -xzf "$ref" -C "$stage/reference"
(cd "$stage/reference" && sha256sum --quiet -c SHA256SUMS)
cd "$stage"
mkdir -p kit/{fixtures,licenses,share/tower/library/graphics}
cp build/towerc.exe kit/
cp build/check.exe "$recipe/check.cmd" reference/qualified/source/location_{vertex,fragment}.tower kit/fixtures/
cp "$root/scaffolding/examples/shader_indirect/shaders/fire_vertex.tower" kit/fixtures/
cp "$root"/scaffolding/examples/shader_compute/{allocation/allocate,storage_pair/record}.tower kit/fixtures/
cp "$root"/scaffolding/{bedrock,foundation,foundation_syntax,tower,types}.tower kit/share/tower/
cp "$root"/scaffolding/library/{checked,vector}.tower kit/share/tower/library/
cp "$root"/scaffolding/library/graphics/{flat_location,compute_parameters,compute_parameters_types,shader_checks}.tower kit/share/tower/library/graphics/
unzip -j "$tools" install/bin/spirv-as.exe install/bin/spirv-val.exe -d kit
cp "$recipe/README.md" kit/
printf '%s\n' "$revision" > kit/SOURCE
cp "$root/bootstrap/linux-x64/LLVM-LICENSE.txt" kit/licenses/
cp "$recipe"/licenses/*.txt kit/licenses/
debian_docs=${DEBIAN_DOC_DIR:-/usr/share/doc}
cp "$debian_docs/mingw-w64-common/copyright" kit/licenses/MinGW-w64.txt
cp "$debian_docs/gcc-mingw-w64-x86-64-posix-runtime/copyright" kit/licenses/GCC-runtime.txt
cp /usr/share/common-licenses/GPL-3 kit/licenses/GPL-3.txt
cd kit
(find . -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum) > ../SHA256SUMS
mv ../SHA256SUMS .
find . -type f -exec chmod 644 {} +
find . -type f -exec touch -d '1980-01-01 00:00:00 UTC' {} +
find . -type f | LC_ALL=C sort | TZ=UTC zip -X -q ../kit.zip -@
ln ../kit.zip "$out"
sha256sum "$out"
