#!/usr/bin/env bash
# Compare recorder replacement using the same installed guest and frozen pixels.
set -euo pipefail
out=$(realpath -m "${1:?usage: check_recorder.sh NEW_DIR}")
here=$(cd "$(dirname "$0")" && pwd)
root=$(realpath "$here/../../../..")
compiler=$(realpath -e "${TOWERC:?path to the Linux development compiler}")
mkdir "$out"
unpack() {
    local archive=$root/docs/evidence/$1 dest=$out/$2
    printf '%s  %s\n' "$3" "$archive" | sha256sum --strict -c -
    mkdir "$dest"
    tar -xf "$archive" -C "$dest"
    (cd "$dest" && sha256sum --strict --quiet -c SHA256SUMS)
}
unpack scene_mip_5667ed65.tar.gz reference 6053146a4bcbd4312cf28d381101457068a49e2fb040ab36a23ad345f0d20f5f
unpack scene_mip_encoder_581119b4.tar.gz baseline b82da4c20c53933916a8f565058d01a67daf5158f5215434cd4bb0797428a617
mkdir "$out/build" "$out/release"
make -C "$out/build" -f "$here/Makefile" TOWERC="$compiler" sources="$(dirname "$compiler")/share/tower" \
    install DESTDIR="$out/release/install/stock"
cmp "$out/"{baseline,release}/install/stock/scene_mip.wasm
for arm in baseline release; do
    ln -s "$out/reference" "$out/$arm/reference"
    node "$here/check_browser.mjs" "$out/$arm" "--recorder-$arm"
done
