#!/usr/bin/env bash
set -eu
expected=$(realpath "$1")
build=$PWD
run=$(mktemp -d "$build/run.XXXXXXXX")
objcopy --dump-section ".tower.spirv=$run/linked.spv" linked /dev/null
cmp selected.spv "$run/linked.spv"
spirv-val --target-env vulkan1.1 "$run/linked.spv"
rm "$run/linked.spv"
cd "$run"
cp "$build/linked" .
./linked </dev/null > completed.log
cat completed.log
grep -qx 'compute fence signaled' completed.log
grep -qx 'validation_warnings_errors=0' completed.log
cmp readback.bin "$expected"
sha256sum readback.bin
mkdir negative
cd negative
status=0
"$build/short_range" </dev/null > rejected.log 2>&1 || status=$?
cat rejected.log
test "$status" = 1
grep -qx 'invalid Vulkan compute shader byte span' rejected.log
if grep -qx 'compute submitted' rejected.log || test -e readback.bin; then exit 1; fi
