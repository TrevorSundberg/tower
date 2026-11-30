# Linux x64 C shader-module entry, slot 12

Assignment `31e3de36-8175-4013-b2d6-368435dfb3d6` is ready for rendering
manager review. The incremental Git bundle carries HEAD
`c41428c4de27a8a135370b008a8b61c8885168dc` on the authorized shader ref
`refs/heads/rendering/vulkan-shader-module-39e33fd4` at
`d779b775ddf6434b976e6214670507446a707f13`, which includes worker source
`39e33fd4816c73c612b9747b5c0fedbb65694daf`. The shared checkout was
already seven commits ahead with an unstaged readback document. Its
initial rebase refused. This work used its own checkout and ended with
a pinned-ref rebase and a clean bundle replay. The queue-completion
packet and its replay had finished before these builds.

## Draw link and ownership

The standalone object is `bin/shader_module_c.o`, 1360 bytes, SHA-256
`a5b21cb8757eaffbedb0217cf12dc97aacf8a62059ebe6f8eb955b2f1098a381`.
Include `shader_module_c.h`. Link the object and `-lvulkan` with the
application's ordinary C linker. The optional `bin/libtower_shader_module.so`
has SHA-256 `196d0784dc8d8bd750d1a697968beb891bcb8f5b705d45c40ac0ba9a2826345c`.
The sole exported function is `tower_vk_try_create_shader_module`. Its
only undefined symbol is `vkCreateShaderModule`. The DSO requires
`libvulkan.so.1`. The two standalone smoke executables cover object
and DSO linkage. The Tower runtime and libatomic in the counted executable
belong to the fixture. See `standalone-final.log`, `elf.txt` and
`symbols-before.txt` for independently compiled C/Tower LLVM signatures,
ELF relocations, widths and the original local symbol.

Use `consumer.c` as the call site after the existing file validation.
Retain Draw's missing-file, byte-length, read and magic checks.
Borrow the live creating logical device and device-compatible words.
Initialize the candidate module to VK_NULL_HANDLE. Use separate, initialized,
writable storage for the signed result. Keep both slots disjoint from all
other inputs. The C caller tests both the returned flag and VK_SUCCESS
before taking the module. Release the word buffer after return. On
success, destroy the owned module exactly once on that same device with
a null allocator after its last use in pipeline creation.

## Observations

The separate C and Tower objects linked without an adapter runtime. At the
C call site the driver-call flag and result were 1 and 0 for each of the
438/273/95-word validated control shaders. File buffers were freed on
return from each loader invocation. Compute and graphics pipeline creation
then succeeded. Both adapters used counted-core13 and physical
device/family/queue 0/0/0.

| Run | Device and driver | Counts and four RGBA8 pixels | Completion |
| --- | --- | --- | --- |
| Hardware | RTX 3090, Vulkan 1.3.289, NVIDIA 565.57.01 | 0 → 112233ff, 1 → 4080bfff | Fence signaled, guards intact, zero validation warnings/errors |
| Software | llvmpipe, Vulkan 1.3.230, Mesa 22.3.6 with LLVM 15.0.6 | 0 → 112233ff, 1 → 4080bfff | Fence signaled, guards intact, zero validation warnings/errors |

The raw GPU words held counts 0 and 1 with command (3,1,0,0,0) in both
passes. Baseline, candidate and traced positive runs matched byte for
byte on stdout per adapter. The C trace records separate successful
zero-word refusals on a live logical device with called=0/result=0/null
slot. The real llvmpipe shader call with induced allocation denial
returned called=1/result=-1/null slot, exited 1 before submission, and
reported zero validation messages. The focused Tower provider additionally
wrote a candidate on its synthetic -2 return. The caller retained its
null slot. The traced missing and wrong third shader runs exited 1 with
both earlier device/handle pairs destroyed once with a null allocator.
All three successful pairs were likewise retired on the positive run.

Both strict draw14 runs refused before shader loading. Draw job 55f87081
reported green 0x7f at 7be8d020 versus 0x80 at 40e70982 for count 16384.
Its original 292/285/84-word inputs were unavailable here. Only the
independent Tower controls ran. Windows, Draw parity, the strict profile,
and GPU timing are unverified.

ASan on the focused checks passed with leak detection. The regular
hardware pixel run passed address checks and C UBSan with leak detection
disabled. Unfiltered LSan on both the pinned baseline and candidate
reported 4075 bytes in 14 allocations. Attribution is open. TSan startup
was denied at ADDR_NO_RANDOMIZE, and one hardware retry hit a nested
SEGV at 0x1048. No TSan run completed. The raw exits, instrumented wrapper
bodies and link maps are included. See `journal.md` for host process
measurements and iteration failures.

## Reproduction

From an extracted, verified packet on a Linux x64 host with the indicated
driver mounts and private Debian SDK, run:

```bash
set -eu
packet=$PWD
sha256sum -c SHA256SUMS
source "$packet/host.env"
export TOWER_READER=kinmen-9a6f54f775076522-reader:TrevorSundberg/tower.git
export LVP_ICD=/tmp/tower12/lvp.json
export REPLAY="$(mktemp -d)/replay"
bash "$packet/replay.sh"
```

Use the registered read URL for the authorized Tower repository. The
script verifies the pinned base and bundle head, builds fresh objects,
runs the standalone C object/DSO smokes and Tower checks, then runs the
two adapters, failure probes and exact hash checks. It needs a new
destination. `replay.log` records the verified clean invocation. For a
different Linux x64 system with a complete native SDK, the short Draw
link recipe is in the checkout at
`scaffolding/library/graphics/vulkan/counted_draw.md`. That object build
only needs the pinned bootstrap/resources, while compiling the C consumer
needs the Vulkan headers and loader.

For full host-12 reconstruction, `prepare_host.sh` uses the recorded
Debian package versions and hashes in a fresh /tmp/tower12. In a fresh
scratch directory run `bash "$packet/prepare_tools.sh"`, then prepend its
tools/usr/bin to PATH after sourcing host.env. Adjust both ICD paths to
the intended driver manifests when replaying on another host. To repeat
the supplemental checks after replay:

```bash
cd "$REPLAY/src"
export OUT="$REPLAY/out" LOGS="$REPLAY/logs"
export TIME_BIN="$(type -P time)"
bash "$packet/profile.sh"
bash "$packet/sanitize.sh"  # exits nonzero for the recorded sanitizer failures
# Run separately to compare the pinned baseline and log individual TSan retries.
bash "$packet/san_controls.sh"
```

The overlay in counted.patch changes only the test call site in an
output-directory copy of the counted loader. audit.c adds link-time
observations for the lifetime runs. The production deliverable is the
Tower wrapper and header. This packet is the worker-to-manager handoff.
