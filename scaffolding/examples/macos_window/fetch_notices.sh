#!/usr/bin/env bash
# Fetch notice texts for the pinned vendor releases ahead of an offline build.
set -euo pipefail
if [[ $# != 2 ]]; then echo "Usage: $0 SDL3.framework OUTPUT_DIRECTORY" >&2; exit 2; fi
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$2"
cp "$1/Resources/LICENSE.txt" "$2/SDL-LICENSE.txt"
cp "$here/COMPONENTS.txt" "$2/"
out=$2
fetch() {
    curl -fsSL --retry 2 "https://raw.githubusercontent.com/$1/$2/$3" -o "$out/$4"
}
notices() {
    local name=$1 repo=$2 revision=$3 license=$4
    shift 4
    fetch "$repo" "$revision" "$license" "$name-LICENSE.txt"
    for text in "$@"; do fetch "$repo" "$revision" "LICENSES/$text.txt" "$name-$text.txt"; done
}
notices MoltenVK KhronosGroup/MoltenVK db66022459ffb663aa2b50f6b018bc2e124f5edf LICENSE
notices Vulkan-Loader KhronosGroup/Vulkan-Loader fa218055ff4948b159f31d43f800c808a13d51df LICENSE.txt \
    Apache-2.0 CC-BY-4.0 HPND-Kevlin-Henney MIT-Khronos-old MIT
# Source revisions in MoltenVK v1.4.2 ExternalRevisions/.
notices SPIRV-Cross KhronosGroup/SPIRV-Cross 6c09849fe88c48eaed08413aa022aaa136a3a057 LICENSE \
    Apache-2.0 CC-BY-4.0 LicenseRef-KhronosFreeUse MIT
notices SPIRV-Headers KhronosGroup/SPIRV-Headers 29981f65241605e08b0ede4cfeb999fe3b723c6a LICENSE CC-BY-4.0 MIT
notices SPIRV-Tools KhronosGroup/SPIRV-Tools 0d6fd73ca73830ccab5fa1f00ed5ed40124e2c55 LICENSE
notices Volk zeux/volk 776893306c5d3b22b6185b5d4a258b81d94572bf LICENSE.md
notices Vulkan-Headers KhronosGroup/Vulkan-Headers e3b1eec08173d6b825cd3ac88c885a63b621504a LICENSE.md Apache-2.0 MIT
notices cereal USCiLab/cereal a56bad8bbb770ee266e930c95d37fff2a5be7fea LICENSE
