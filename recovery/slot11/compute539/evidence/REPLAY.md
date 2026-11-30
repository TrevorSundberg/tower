# Reproduce the checked compute run

From the extracted evidence packet set P to its absolute directory. The
included source.bundle preserves the original rendering commits above Tower
a580e70af42e67d5309c4121737fa9e21652a9dd. Use an authorized local Tower
checkout containing that commit as BASE_REPO. Run on Linux x64.

```sh
set -eu
(cd "$P" && sha256sum --strict --quiet -c SHA256SUMS)
git init -b main src
git -C src fetch --depth 1 "$BASE_REPO" a580e70af42e67d5309c4121737fa9e21652a9dd
git -C src merge --ff-only FETCH_HEAD
git -C src bundle verify "$P/source.bundle"
git -C src pull --ff-only "$P/source.bundle" main
test "$(git -C src rev-parse HEAD)" = "$(cat "$P/REVISION")"
git -C src merge-base --is-ancestor 48c5485b HEAD
python3 -m zipfile -e "$P/compute.zip" site
cd site/shader_compute/webgpu
sha256sum --strict -c SHA256SUMS
python3 -m http.server 8080 --bind 127.0.0.1
```

Open http://127.0.0.1:8080/. The checksummed ZIP includes nine inputs, the
expected bytes, original Tower sources, SPIR-V, generated WGSL, the page
and a README with the exact CLI, CPU link and offline conversion commands.
The application fetches its assets from this origin. The expected results
in decimal are 17, 0, 170, 735, 4369, 2147483682, 2147483665, 51, 34.

## Compiler and browser

Run `unset TOWER_BOOTSTRAP_COMPILER`, choose an empty TOWER_NATIVE_BUILD,
set TOWER_BUILD_JOBS=1, and run `bash playground/scripts/build-native.sh`
in src with CMake, Ninja and LLVM 19 available. Use build/native/towerc
with its adjacent share directory. The copy under driver/ in the packet is
the ordinary final development compiler for this host's Linux x64 / LLVM 19
environment. SPIRV-Tools v2023.1 must be on PATH. The WASI converter tarball
is included. The raw commands use /tmp/compute539 with src/, the verified
producer archive extracted in input/, and this packet in evidence/.
commands/env records the compiler, qualified SPIRV-Tools, LLVM runtime and
GNU time paths on host 11. For the private Debian build root, commands/
contains the SDK package URLs, hashes, restoration and proot command.
The final compiler was built with

```sh
cd /tmp/compute539
bash evidence/commands/restore-sdk.sh
evidence/commands/sdk-run env TOWER_NATIVE_BUILD=/tmp/compute539/final TOWER_BUILD_JOBS=1 bash playground/scripts/build-native.sh
```

For a local ordinary replay of the standalone browser check, install the
checkout's dependencies with `npm ci --prefix playground --ignore-scripts`
and set CHROMIUM to the Chromium executable. On Linux select a working X11
display. Reproduction on host 11 used a dedicated Xtigervnc display at 24-bit
depth and the checksummed Chromium 156 from the producer. browser-env and
the three .jsonl files record its environment, full arguments and version.
From src, run the following against the ZIP's served directory.

```sh
check=scaffolding/examples/shader_compute/webgpu_check.mjs
url=http://127.0.0.1:8080/
env -u VK_DRIVER_FILES -u VK_ICD_FILENAMES node "$check" "$url" defaults defaults
```

The default probe returned exit 1 on this host. In separate fresh processes:

```sh
export VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json
node "$check" "$url" wrong-binding wrong-binding
```

The negative run must report binding 1 absent with compute storage binding 0
expected, exit 1, no dispatch, and release of the buffers and device. For the
accepted run:

```sh
node "$check" "$url" hardware hardware
cmp hardware/readback.bin "$P/checks/expected.bin"
cmp hardware/consumed.wgsl "$P/checks/mix_word.wgsl"
cmp "$P/checks/webgpu-spirv-compute.spv" "$P/legacy/control-compute.1.spv"
cmp "$P/checks/vulkan1.1-compute.spv" "$P/legacy/control-compute.1.spv"
```

See commands/checks and commands/example for jobs 1/4, the control and refusal
matrix, fixture generation and native Tower CLI regression. The second uses
the guest runtime from normal/, the first identical-input clean build. Compare
the final-build CPU output directly with hardware/readback.bin. commands/stress
runs four pairs of concurrent jobs-4 CLI requests. commands/build-san.sh
and commands/sanitize use separate address and thread caches. Rerun those
with fresh result directories so retry counts remain attributable. The
performance tables contain size, jobs, sample (0 is warmup), elapsed/user/system
seconds, max RSS KiB and voluntary/involuntary context switches. The serial
.heap files are GNU libc allocation traces of the towerc process.
