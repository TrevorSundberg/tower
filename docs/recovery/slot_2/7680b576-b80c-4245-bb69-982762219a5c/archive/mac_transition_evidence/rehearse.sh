#!/usr/bin/env bash
# Run from the checkout with this script and replay.tower in the evidence directory.
set -exuo pipefail
root=$PWD
work=$(cd "$(dirname "$0")" && pwd)
tc=$PWD/bootstrap/linux-x64/towerc
src=$PWD/scaffolding/examples/macos_window/transition_observer.tower
lib=(--foundation "$root/scaffolding/foundation.tower" --library --emit object --jobs 1)
(cd bootstrap/linux-x64 && sha256sum -c --quiet SHA256SUMS)
cd "$work"
"$tc" "$src" "${lib[@]}" --target arm64-apple-macos11 -o observer.o
cmp observer.o "$root/docs/evidence/macos_transition_arm64.o"
llvm-nm-19 -u observer.o
"$tc" "$src" "${lib[@]}" --target x86_64-unknown-linux-gnu -o linux-observer.o
"$tc" replay.tower --foundation "$root/scaffolding/foundation.tower" --emit object --jobs 1 --target x86_64-unknown-linux-gnu -o replay.o
clang-19 -Wl,--wrap=usleep linux-observer.o replay.o -o replay
for pair in decorated/ok borderless/ok decorated/bad-repeat borderless/displaced decorated/missing-decoration decorated/stale borderless/bad-blue decorated/scaled decorated/wrong-window decorated/no-display decorated/no-post decorated/no-capture decorated/missing-sdl; do
    mkdir -p "cases/$pair"
    (
        cd "cases/$pair"
        : >app.stdout; : >app.stderr
        result=0
        "$work/replay" "${pair%/*}" "${pair#*/}" >observer.log || result=$?
        echo "$result" >observer.exit
        if [[ $pair == */ok ]]; then test "$result" = 0; else test "$result" = 1; fi
    )
done
