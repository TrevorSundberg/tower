#!/bin/bash
set -eu
for pair in plain_base:flat plain_release:flat plain_release:perspective observed:perspective; do
 bash .lsan/out/launch.sh "${pair%:*}" "${pair#*:}" edit-resize on 1
done
bash .lsan/out/setup-controls.sh
bash .lsan/out/launch.sh plain_release perspective edit-resize trace 1
