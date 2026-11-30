# Host 12 frame submission handoff

Assignment `1c0ecea2-1128-48e2-ad91-065fce8a468d`. The incremental Git
bundle advertises HEAD `08a30b04956d0443c74ee9a3dbbc1acbeff23ba6`.
Its only prerequisite is `163976c1bcd89130e2a9c2f75d4c9cf6659ee8ef`.
The implementation is `a2c1560fabf79a98ddcfb839660c33cb2af2cb09`, tests
are `addc779afdb0411ade6714aad7404b8306f37f66`, and the tip updates the
contract and journal. The private checkout used main and the registered Tower
reader. The shared checkout remains at 9d4f7286 with its existing readback edit.
Publication belongs to the rendering manager. The compiler, Windows, shader
C ABI, CI and worker configurations have no diff in the bundle.

## ABI and observations

```c
#include "frame_submit.h"
VkResult tower_vk_queue_submit_one_v1(VkQueue queue, const VkSubmitInfo *info, VkFence fence);
```

The production object and libtower_frame_submit.so export this symbol and
import only vkQueueSubmit. The compiled Tower body passes count 1 and the
original pointers. No allocation, retention, wait, logging or resource mutation
is performed in that body. The existing synchronous entry consumes the signed
result and retains its prior recovery policy. Inspect shared.nm, abi-checks.log,
base-dynamic-symbols.txt and integrated-dynamic-symbols.txt.

Linux x86-64 selected the discrete RTX 3090 on PCI 10de:2204, bus 81:00.0,
NVIDIA 565.57.01, Vulkan 1.3.289, family 0 queue 0. All ordinary hardware
and gated runs enabled Khronos 1.3.239 validation with synchronization checks.
Every completed positive fixture reported zero warnings/errors. The processor
was an EPYC 7282 with affinity 0–31 and quota 15.36 CPUs. Disk availability
rounded to 93 GiB before and after builds. No software-adapter timings.

| Mode | Process exit | Observation |
| --- | ---: | --- |
| Prior receipt executables, rebuilt pinned originals, integrated clear and counted | 0 each | Complete logs matched byte-for-byte. Four additional audited runs saw one real submit and one matching signaled fence per process. |
| Standalone recording | 0 | Raw, external Tower and C-through-ELF calls each passed both descriptor shapes, success and −4. Snapshots cover pointer identity, pNext, counts, masks, value/handle arrays and the original descriptor on entry and after return. Faults were injected before driver dispatch. |
| Gated raw / shared | 0 / 0 | One producer, one measured subject, one consumer on real hardware. The producer waits for timeline value 1 and signals binary acquired. The subject waits at 0x10000, sets the GPU event and signals binary ready. The caller sees its original fence pending, enqueues the binary consumer, releases from host, waits for both fences and reads the event. |
| submit_and_wait_checks normal / terminal | 0 / 134 | Normal matrix checks full call order, data-use permission and release. Terminal child logs wait −1 and drain −2 and aborts. |
| Both ordinary callers, submit OOM / recoverable wait / terminal | 1 / 1 / 134 each | OOM stub bypasses driver, no wait or map. After a real submit, injected wait failure causes a real queue-idle drain, signaled fence and cleanup without mapping. Synthetic terminal controls abort before cleanup. |

A failed asynchronous return grants no permission to consume data or blanket
permission to release potentially submitted objects. OOM on submit leaves
their referenced state unaffected. For a lost or ambiguous submit the caller
must establish retirement and must not rely on the failed submission to signal
its fence. No real device loss or failed driver submit occurred here.

The caller capacity, offset, loan and pitch were 32, 4, 24 and 12 bytes.
The two counted records were (count, indexCount, instanceCount, firstIndex,
vertexOffset, firstInstance) = (0,3,1,0,0,0) and (1,3,1,0,0,0).
Clear and zero produced four 112233ff texels. One produced four 4080bfff.
Each complete guarded output, byte 0 through byte 31, follows.

```text
a5a5a5a5112233ff112233ffa5a5a5a5112233ff112233ffa5a5a5a5a5a5a5a5
a5a5a5a54080bfff4080bfffa5a5a5a54080bfff4080bfffa5a5a5a5a5a5a5a5
```

captures/ contains the actual bytes decoded from the direct and integrated
stdout, checked against accepted-captures.sha256. The pinned span oracle
SHA-256 is b74c48a8da072dcd235efbcb06b2fe64f6f9ce588957e3b67d7fa7d1a5465e44.
All 258 manifest entries of c6689824 were rechecked. Its archive and manifest
were independently matched before reuse. That contract records that the
original compiler-manager fixture was unavailable on the previously checked
refs. No new checksum for that original is implied.

## Timings and sanitizers

Five paired warm-file, fresh-process samples per mode ran serially after the
checked hardware outputs. Raw/shared median submit-return times were 38.339 /
43.130 µs. Host signal through the original fence wait measured 212.188 /
206.598 µs. These are host-clock intervals. Wall/CPU seconds and peak KiB
for clear were 0.30/0.29/91564 direct and 0.30/0.30/91508 integrated. For
counted they were 0.31/0.30/94388 and 0.31/0.30/94600. Five samples cannot
resolve intrinsic wrapper overhead. See process.time, samples/, compile.time
and the journal for individual results and serial/four-worker builds.

ASan with leak detection passed recording and the synchronous ownership
controls (0). Address-only hardware clear, counted and gated shared passed
(0). Full leak detection exited 1 with 3511 B / 8 allocations for clear and
4075 B / 14 for counted, consistent with the accepted direct controls.
Gated raw/shared both retained 3560 B / 11 allocations. The ASan gated
comparison uses the same timeline and binary resources in each mode.

TSan had completed standalone passes for recording and sync checks as well
as startup failures (personality denied, 139). Both ordinary GPU processes
failed startup. Tracing the gated raw/shared controls captured separate runs
that cleared that startup check and exited 66. Both had a TSan SEGV reading
0x1048, with PC at libclang_rt.tsan-x86_64.so + 0xd57cb. The runtime is
stripped and symbolization returned unknown. There is no race-freedom
conclusion from the failed GPU runs. The Tower LLVM instrumentation driver
supports ASan and TSan. Clang's undefined-behavior instrumentation applied
to the C transport only. Instrumented IR and linker maps accompany all
relevant runs. Sanitizer scripts return nonzero when any collected mode fails.

This receipt covers Linux offscreen Vulkan. Draw's independent receipt
0802577c-6a4f-4455-8028-52ffbf830192 is recorded in the checked contract at
manager-reported archive SHA-256
625a12f02632d88c97180238e5fbefec53978f88cd1ab06615dead61e6009f2c.
Draw's three-frame offscreen, acquire trials and bypassed guarded-clear −4
were distinct. No Draw checkout or app ran here. Displayed WSI, Draw linked
to this export, its intermittent validated-C exit 139, actual driver device
loss and additional platforms remain open.

## Replay

Extract the receipt into a private directory. It contains the DSO, header,
normal Linux binaries and incremental bundle. Use the registered Tower reader
for the base. On host 12 the existing verified SDK is in /tmp/tower12.
On fresh Debian bookworm amd64, prepare_host.sh uses the pinned Debian
packages and checksums to populate that location. Provide access to the
NVIDIA device and recorded driver ICD. The frozen three SPIR-V files are
included with after-binary.sha256. No shader compiler or Draw input is needed.

```bash
packet=$PWD
sha256sum -c --quiet SHA256SUMS
export REPLAY="$(mktemp -d)"
bash "$packet/replay.sh"
```

This fetches the exact prerequisite, builds and runs the direct fixtures,
verifies and applies the bundle, repeats the builds and checks outputs,
stripped fixture hashes and identical DSO bytes. It then runs both ABI
paths, the bounded gate, synchronous controls, ordinary positive/failure
audits and raw capture verification. clean-replay.log and clean-replay/
record an independent replay on host 12. In the normal build directories:

```bash
./readback_fixture 0
./counted_fixture counted-core13 shaders/produce.comp.spv shaders/triangle.vert.spv shaders/color.frag.spv
# integrated build directory
./recording
timeout -k 2 15 ./gate raw
timeout -k 2 15 ./gate shared
./checks
(ulimit -c 0; ./checks terminal)   # expected SIGABRT
```

To repeat timing and sanitizer observations after replay, use its scratch
logs and build directories. GNU time came from the recorded Debian package.

```bash
source "$packet/host.env"
export ROOT="$REPLAY" E="$REPLAY/logs" OUT="$REPLAY/integrated"
mkdir "$REPLAY/time-sdk"
(cd "$REPLAY/time-sdk" && apt-get download time=1.9-0.2 &&
  rg '  time_' "$packet/extra-packages.sha256" | sha256sum -c - &&
  dpkg-deb -x time_1.9-0.2_amd64.deb .)
export TIMER="$REPLAY/time-sdk/usr/bin/time"
cd "$REPLAY/src"
bash "$packet/profile.sh"
# Execute each independently to keep every real sanitizer exit.
bash "$packet/instrument.sh"
bash "$packet/san-external.sh"
bash "$packet/san-controls.sh"
bash "$packet/tsan-trace.sh"
```

source.sha256, tools.sha256, build-products.sha256, base-products.sha256,
binary and stripped manifests identify the exact frozen inputs and products.
SHA256SUMS covers all payloads. Initial failures and their corrected
commands are retained. The implementation has no dependency on the source
tree or publication of the concurrent shader C ABI or Windows jobs.
