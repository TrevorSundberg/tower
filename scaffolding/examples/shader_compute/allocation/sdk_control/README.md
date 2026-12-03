# Replaying the ordinary ALLOCATE leak comparison

This Linux x64 control reads the exact shader extracted from the ordinary ELF and
the 96-case binary packet. Tower owns the fixture loop, descriptors, command
recording, submission, mapped readback and release order. The C translation
unit uses the Vulkan SDK for headless instance/device discovery and validation
callbacks. The control calls the Vulkan loader using the SDK ABI declarations.
Its link map and symbol table are in the evidence packet.

From the Tower checkout, use a fresh directory and the original compiler and
application sources. The host needs Debian 12 x64, Clang/LLVM 19.1.7, GNU
binutils, util-linux `script`, SPIRV-Tools, NVIDIA's hardware ICD and
`nvidia-smi`. Set `TOWER_SYSROOT`, `TOWER_LLVM_ROOT`, `SDK` and the library
search path for those installations. The captured `host.env` records the exact
external tool roots on slot 10. An ordinary Debian installation can use
`TOWER_SYSROOT=/` and `TOWER_LLVM_ROOT=/usr/lib/llvm-19`.

```bash
set -euo pipefail
d=$PWD/scaffolding/examples/shader_compute/allocation/sdk_control
work=$(mktemp -d)
mkdir "$work"/{original,sys,packages}
packet_rev=48ea0991cea697dcf509c3b984407f2c90b706e2
source_rev=bf3819846aa04fa0a948963374fddcfc8d5e5da1
git show "$packet_rev:docs/evidence/parameter_compute_bf381984.tar.gz" >"$work/packet.tgz"
git show "$packet_rev:distributions/tower-parameter-compute-bf381984-linux-x64.tar.gz" >"$work/kit.tgz"
(cd "$work" && sha256sum -c <<'SUMS'
24697f051c4342b570335f06e4680b750a91cbe23fdb3ccc9d4443dfd1a880f0  packet.tgz
ed810b3e41f1bfaaa69195b3d3566d9226018e666a97bfb872bc242887a0efa8  kit.tgz
SUMS
)
tar -xf "$work/packet.tgz" -C "$work/original"
tar -xf "$work/kit.tgz" -C "$work"
(cd "$work/original" && sha256sum -c SHA256SUMS)
(cd "$work/linux-x64" && sha256sum -c SHA256SUMS)
git archive "$source_rev" scaffolding | tar -x -C "$work"
(
  cd "$work/packages"
  apt-get download libvulkan1=1.3.239.0-1 libvulkan-dev=1.3.239.0-1 \
    vulkan-validationlayers=1.3.239.0-2 libatomic1=12.2.0-14+deb12u1 \
    libclang-rt-19-dev=1:19.1.7-3~deb12u1
  grep -E '  (libclang-rt-19-dev|libvulkan1|libvulkan-dev|vulkan-validationlayers|libatomic1)_' \
    "$work/original/inputs/debian.sha256" | sha256sum -c
  for file in *.deb; do dpkg-deb -x "$file" "$work/sys"; done
)
export VK_ICD_FILENAMES=/etc/vulkan/icd.d/nvidia_icd.json
bash "$d/build.sh" "$work/linux-x64" "$work/scaffolding" "$work/sys" "$work/build" >"$work/build.log" 2>&1
bash "$d/run.sh" "$work/original" "$work/build" "$work/sys" "$work/results"
```

The runner saves both complete process logs and exit codes before comparing
the fenced results with `reference/expected.bin`. Each process on slot 10
returned 1 during leak detection after its guarded output matched. The runner
also returns nonzero on those exits. The device must expose a compute-capable
queue in family zero. Keep the extracted Debian SDK in place while running
the binaries. The link recipe retains the validation layer by its absolute
path so that LSan can identify its allocation frames during process exit.
