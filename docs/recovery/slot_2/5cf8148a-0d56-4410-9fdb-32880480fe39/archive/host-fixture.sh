#!/bin/bash
set -eu
. build/startup_display/env.sh
uname -srm
lscpu |rg 'Architecture:|CPU\(s\):|Model name:|Thread\(s\) per core:|Core\(s\) per socket:'
taskset -pc $$
nvidia-smi --query-gpu=name,driver_version --format=csv,noheader
clang-19 --version
sway -v
git rev-parse HEAD HEAD^
git rev-parse 3dd5f11f^ 3dd5f11f
for name in readback_rows readback_oracle; do
    p="scaffolding/library/graphics/vulkan/$name.tower"
    git show "3dd5f11f:$p" | sha256sum
    test -z "$(git ls-tree a580e70a "$p")"
done
