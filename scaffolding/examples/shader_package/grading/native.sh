#!/usr/bin/env bash
# Run in the directory containing the selected modules and verified LUT.
set -euo pipefail
exe=$(realpath "${1:?native fixture required}")
mkdir -p captures
export CHECK_VERTEX=vertex.spv CHECK_VERTEX_SIZE=$(wc -c < vertex.spv)
export CHECK_VERTEX_SHA=$(sed -n 's/^sha256=//p' vertex.spv.manifest)
for name in grade edited alpha; do
    CHECK_FRAGMENT=grade.spv CHECK_IMAGE_SLOT=298 CHECK_SAMPLER_SLOT=806 CHECK_LUT=lut.bin
    if [[ $name == edited ]]; then CHECK_FRAGMENT=edited.spv CHECK_IMAGE_SLOT=17 CHECK_SAMPLER_SLOT=3; fi
    if [[ $name == alpha ]]; then CHECK_LUT=alpha.bin; fi
    export CHECK_FRAGMENT CHECK_IMAGE_SLOT CHECK_SAMPLER_SLOT CHECK_LUT
    export CHECK_FRAGMENT_SIZE=$(wc -c < "$CHECK_FRAGMENT")
    export CHECK_FRAGMENT_SHA=$(sed -n 's/^sha256=//p' "$CHECK_FRAGMENT.manifest")
    for filter in linear nearest; do
        export CHECK_FILTER=1
        if [[ $filter == nearest ]]; then CHECK_FILTER=0; fi
        for format in float srgb; do
            export CHECK_FORMAT=$format CHECK_CAPTURE="captures/$name-$filter-$format.bin"
            echo "$CHECK_CAPTURE"
            "$exe"
        done
    done
done
