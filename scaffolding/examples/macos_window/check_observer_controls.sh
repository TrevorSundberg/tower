#!/usr/bin/env bash
# Replay the nine saved frames and the game's two stderr files from run 46298115348.
set -euo pipefail
observer=$1
prior=$2
profile=b4448f8fc1c80bab450493b8f106f25fd01dcd3e2a2024feea6af8ac9e7e4ad4
orange=2643169
green=5941784

reject() {
    local reason=$1 status=0 output
    shift
    output=$("$observer" "$@" 2>&1) || status=$?
    echo "$output"
    if [[ $status != 1 ]] || ! grep -Fq "$reason" <<<"$output"; then
        echo "Expected exit 1 and '$reason' from $*; exit $status" >&2
        return 1
    fi
}

for style in decorated borderless; do
    for phase in initial plain-return fullscreen held-return restored; do
        if [[ $style/$phase == borderless/restored ]]; then continue; fi
        case "$style/$phase" in
            */plain-return|decorated/restored|borderless/held-return) color=$green ;;
            *) color=$orange ;;
        esac
        "$observer" --sample "$prior/$style/$phase-latest.png" "$profile" "$color"
    done
    reject 'no SDL repeat in Return sequence' --returns "$prior/$style/app.stderr"
done

frame=$prior/decorated/initial-latest.png
reject 'PNG phase-color=FAIL' --sample "$frame" "$profile" "$green"
srgb=$(shasum -a 256 '/System/Library/ColorSync/Profiles/sRGB Profile.icc' | cut -d' ' -f1)
reject 'missing or mismatched capture ICC profile' --sample "$frame" "$srgb" "$orange"
