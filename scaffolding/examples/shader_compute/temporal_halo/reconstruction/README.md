# Temporal halo reconstruction

Linux x86-64 producer [d5629fb3](https://github.com/TrevorSundberg/tower/commit/d5629fb3800d71da66b0a88e09631f829b85e321)
was built with the checked-in development bootstrap and LLVM 19.1.7.
The archive contains its executable and entire installed resource tree. Run
from the repository root with LLVM 19 available to the loader and `SDK` set
to the Vulkan SDK root.

```bash
set -euo pipefail
out=$(mktemp -d)
kit=$out/sdk
mkdir "$kit"
archive=distributions/tower-halo-exp-d5629fb3-linux-x64.tar.gz
echo "f662a6c85c4bc5aeaaf57af70646c3855041c5cfc200a2236abae6c90d7f5b67  $archive" | sha256sum -c
tar -xzf "$archive" -C "$kit"
(cd "$kit" && sha256sum --strict --quiet -c SHA256SUMS)
export TOWERC=$kit/towerc TOWER_SHADER_RESOURCES=$kit/share/tower
f=scaffolding/examples/shader_compute/temporal_halo
bash "$f/reconstruction/check_scalar.sh" "$out/scalar"
```

Declare `extern fn expf(x: f32): f32;`. The post-barrier case copies the
selected shared texel into a local and replaces red with `expf(picked.r)`.
The checked scalar emits WGSL SHA-256 `cc999c31a2cad076081dbd79ded4b9ba9c16e8322e2b31800117e9f56bd479bd`
and Vulkan 1.1 SPIR-V `d04a73116040eb3246a4bdad54414e2d1666fb9036316611966e0bf5cedb028b`.
Rebuild the producer at its source revision with
`bash playground/scripts/build_linux_x64.sh NEW_DIRECTORY`.
