#!/usr/bin/env bash
set -euo pipefail
build=$PWD
run=$(mktemp -d "$build/receipt.XXXXXXXX")
cd "$run"
layout=3:23
sed 's/^stage=compute$/stage=vertex/' "$build/words.spv.manifest" > wrong-stage
head -c -4 "$build/words.spv" > short.spv
refuse() {
    local status=0
    INDEXED_STORAGE="${3:-$layout}" NATIVE_ELF=1 ARTIFACT="$1" MANIFEST="$2" OUTPUT=rejected.tower \
        "$build/embed" > refused.log || status=$?
    test "$status" = 1
    grep -Fx 'incompatible indexed shader receipt or bytes' refused.log
    test ! -e rejected.tower
}
refuse "$build/words.spv" wrong-stage
refuse "$build/words.spv" "$build/words.spv.manifest" 1:7
refuse short.spv "$build/words.spv.manifest"
