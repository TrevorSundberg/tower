#!/usr/bin/env bash
set -euo pipefail
if [[ $# != 1 ]]; then echo 'Usage: build-temporal-receipt.sh OUTPUT_DIRECTORY' >&2; exit 2; fi
repo=$(cd "$(dirname "$0")/../.." && pwd)
compiler=$(bash "$repo/playground/scripts/build-bootstrap.sh")
resources=$(dirname "$compiler")/share/tower
example="$repo/scaffolding/examples/temporal_receipt"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
sdk=${WASI_SDK_PATH:-$HOME/.cache/tower/wasi-sdk/wasi-sdk-34.0-x86_64-linux}
if [[ -x "$sdk/bin/clang" && -x "$sdk/bin/wasm-ld" ]]; then
    cc="$sdk/bin/clang"
    linker="$sdk/bin/wasm-ld"
else
    cc=clang-19
    linker=wasm-ld-19
fi
"$compiler" "$example/web.tower" --library --jobs 1 --target wasm32-unknown-unknown --emit object -o "$scratch/fare.o"
"$cc" --target=wasm32-unknown-unknown -c "$resources/runtime-wasm32.ll" -o "$scratch/runtime.o"
"$linker" --no-entry --strip-debug --export=fare_open --export=fare_close --export=fare_edit \
    --export=fare_value --export=fare_entries "$scratch/fare.o" "$scratch/runtime.o" -o "$scratch/fare.wasm"
mkdir -p "$1"
cp "$example/site/index.html" "$example/site/execution-flash.css" "$example/site/receipt.css" "$example/site/receipt.mjs" "$scratch/fare.wasm" "$1/"
