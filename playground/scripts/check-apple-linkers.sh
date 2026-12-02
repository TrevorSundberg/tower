#!/usr/bin/env bash
# Native consumer for either unpacked Linux linker archive.
set -euo pipefail
[[ $# == 2 && $1 =~ ^[0-9a-f]{40}$ ]] || { echo 'Usage: check-apple-linkers.sh SOURCE_REVISION UNPACKED_DIRECTORY' >&2; exit 2; }
case $(uname -sm) in
    'Darwin x86_64') cpu=x64; key=mac ;;
    'Darwin arm64') cpu=arm64; key=mac-arm ;;
    *) echo 'The linker execution checks require native Intel or arm64 macOS' >&2; exit 1 ;;
esac
cd "$2"
printf '%s\n' "$1" | cmp - source-revision
shasum -a 256 --check SHA256SUMS
result=0
check_image() {
    local image=$1
    chmod +x "$image" || return 1
    codesign --verify --strict --verbose=2 "$image" || return 1
    "$image"
}
if [[ -d cli-executables ]]; then
    for mode in raw optimized; do
        dir=macho-$cpu-$mode
        (chmod +x "$dir/reference-$mode" && "./$dir/reference-$mode") || result=1
        check_image "./$dir/tower-$mode" || result=1
        check_image "./cli-executables/cli-$cpu-$mode" || result=1
    done
else
    printf '%s\n' f7545d65b019fdbb1e42d28da5b013f1abaceae8 | cmp - release-revision
    check_image "./$key.macho" || result=1
    check_image "./library-$key.macho" || result=1
fi
exit "$result"
