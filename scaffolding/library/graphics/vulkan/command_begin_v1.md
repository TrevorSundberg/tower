# draw-tower-command-begin/v1

Draw confirmed this mapping at `draw.c:1841` in
`30b66f597b33c6f88964779f0ab1b87e847dc839`, with its declaration and
implementation in `tower/vulkan_commands.h` and `tower/vulkan_commands.tower`. Draw's
`draw_vk_command_begin_v1` and the reusable Tower entry each take one
primary command buffer handle by value and return a signed `VkResult`.
Tower implements the entry in `command_begin.tower` with an `i32` result.
The header accepts ordinary Vulkan C types.

```c
#include "frame_submit.h"

VkResult tower_vk_command_begin_v1(VkCommandBuffer cmd);
```

## Before and after the call

The caller owns a live non-pending primary from a pool created with
`VK_COMMAND_POOL_CREATE_RESET_COMMAND_BUFFER_BIT`. It synchronizes host
access to the buffer and pool and establishes completion of every
submission using the primary. The function resets that buffer exactly
once with flags zero. Only successful reset reaches begin. Its local
`VkCommandBufferBeginInfo` has `sType = 42`, null `pNext`,
`flags = VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT` (1), and null
`pInheritanceInfo`. All host storage used by the operation is local
to the call.

| Vulkan outcome | Loader trace | Returned result | Caller consequence |
| --- | --- | --- | --- |
| Reset fails | R | Exact reset result | Stop before recording. |
| Reset succeeds, begin fails | RB | Exact begin result | Reset already succeeded. Stop before recording. |
| Both succeed | RB | VK_SUCCESS | Record one submission's work on this primary. |

Draw's raw C path checks each Vulkan expression. Its Tower-enabled C path
checks the single helper expression. Draw's fatal diagnostic format is
`Vulkan error %d at line %d: %s`, with exit 1. Identical signed results
can come from either Vulkan operation. The trace distinguishes them in
tests. The return value alone carries no failed-operation tag.

Draw waits for the prior frame before reuse. An out-of-date acquire
returns before fence reset and begin. After an accepted acquire the render
caller resets its fence before calling begin. The guarded-clear caller
resets its fence after end, before submit. Upload/prewarm callers can
retire work synchronously. Acquisition, fence operations, external queue
synchronization, end, submit, frame history, presentation and destruction
stay with their respective callers. A frame that fails before submit
cannot wait for its reset fence to signal for that frame. Fresh buffers
in the one-shot Tower fixtures retain direct begin with flags zero from a
pool with flags zero. [End and submit lifetime](command_end_v1.md)

## Linking from C on Linux x86-64

From the Tower root, set `vulkan_loader` to the SDK's absolute loader path.
The following builds a standalone C-linkable begin object and a DSO with
all three frame operations. Applications that already have the verified
end/submit object can reuse it.

```sh
v=scaffolding/library/graphics/vulkan
bootstrap/linux-x64/towerc "$v/command_begin.tower" --library --jobs 1 -o command_begin.o
bootstrap/linux-x64/towerc "$v/command_end.tower" --library --jobs 1 -o command_end.o
x86_64-linux-gnu-ld -shared -z defs command_begin.o command_end.o "${vulkan_loader:?}" \
    -soname libtower_frame_submit.so -o libtower_frame_submit.so
```

To link the standalone object directly to a Linux Draw caller that imports
`draw_vk_command_begin_v1`, use the GNU linker to bind that name in the
executable. Supply Draw's usual object and library arguments in the Bash
arrays below, including its other command implementations. The begin
definition comes from `command_begin.o` exactly once.

```bash
cc "${draw_objects[@]}" command_begin.o -Wl,--defsym,draw_vk_command_begin_v1=tower_vk_command_begin_v1 \
    "${draw_libs[@]}" "${vulkan_loader:?}" -o draw
```

The checked expression in Draw stays `VK(draw_vk_command_begin_v1(cmd))`.
Slot 12 exercised this link with a Vulkan-header C caller importing the Draw
name and the offscreen counted fixture. Both names resolved to the same
instruction address. The shared-library test uses the Tower symbol directly.

| Product | SHA-256 on host 12 |
| --- | --- |
| command_begin.o | `4c8e8e1da85e03cf270fda962a6d8c0b8146c3db86409edc82adfb378908f75f` |
| command_end.o | `e6cb394beffaf44bce041603f58af6c29bf934e0edd8d408d56cd16857a9c5d1` |
| libtower_frame_submit.so | `289df8122bdf427a0be737c8da5f4d38772767dc03a0ece38b237affe867dd2c` |

The begin object defines `tower_vk_command_begin_v1` and imports
`vkResetCommandBuffer` and `vkBeginCommandBuffer`. The DSO also defines
`tower_vk_command_end_for_submit_v1` and `tower_vk_queue_submit_one_v1`
and imports `vkEndCommandBuffer` and `vkQueueSubmit`. Draw independently
reproduced the previous combined end/submit object and passed 31/31 CPU
checks for those two entries. Draw's slot 10 linked Vulkan run is pending.

## Clean repeat and observed results

From the extracted host 12 receipt for assignment
`e576d09c-c639-4b78-aafb-bd90e2144800`, run the following with the local
SDK and a checkout containing `09769704`.

```sh
REPLAY=$(mktemp -d) LOCAL_TOWER=/tmp/end-confirmed-74b8/clean bash replay.sh
```

The clean repeat verifies input hashes, builds the Linux objects and
DSO, and runs the isolated recording loader, gated binary-semaphore case,
one-shot controls and the reusable offscreen caller. The latter runs as:

```sh
./counted_fixture reuse-core13 shaders/produce.comp.spv shaders/triangle.vert.spv shaders/color.frag.spv
```

On the discrete RTX 3090 (PCI 10de:2204, Vulkan 1.3.289, NVIDIA
565.57.01), three frames used the same pool, primary and fence. The
initial begin used flags zero. Each successful fence wait and signaled
status preceded the next fence reset, command reset and one-time begin.
Each frame supplied two 24-byte GPU count/indirect records and two
32-byte guarded captures. Count zero yielded four `112233ff` pixels.
Count one yielded four `4080bfff` pixels. Their staging positions swapped
in frame two. The ordinary Tower, raw Vulkan C and C-through-DSO callers
matched every byte, including guards, with zero synchronization-validation
warnings or errors.

The recording loader exercised zero, −1 and −4 results, including the
same error at either call. The C header check compared all begin-info
member addresses and values. Injected reset/begin failures on frame two
returned −1 without a second submit. All six hardware cases that
returned to the owner for teardown exited 1 with zero validation
warnings/errors. Four fatal recording cases exited 1. Raw C identified
the particular Vulkan expression. The DSO caller identified its single
helper expression for both faults.

In a separate immediate-exit experiment with a live device, one C-through-
DSO reset fault printed the correct diagnostic and then exited 139. All
12 subsequent raw/shared trials (three per stage and path) exited 1.
With the ASan runtime preloaded, shutdown signals also appeared in the raw
Vulkan C path. One such faulting PC was inside the executable range
previously mapped for NVIDIA's eglcore library. The same process loader
log records unloading that library. The cause remains unverified. The
replay checks the diagnostic,
the recorded operations and the actual process exit independently.
Displayed WSI, real device loss, noncoherent readback and Draw execution
of this begin object remain unverified.

## Frozen raw and linked baseline comparison

The two host 12 executables were built from Tower
`06d47a5d287d4f44e71b5b61a15841f18938b113`. The baseline uses
`begin_raw` from `command_begin_checks.c`. The candidate uses
`begin_from_c` from the same file, which calls the exported
`tower_vk_command_begin_v1` in the adjacent shared library. Both link
the same counted fixture with its local begin definition removed.

| Receipt-relative path | Role |
| --- | --- |
| `pair/bin/raw` | Raw Vulkan C baseline executable |
| `pair/bin/shared` | C caller of the externally linked Tower candidate |
| `pair/bin/libtower_frame_submit.so` | DSO loaded by that caller |
| `bin/command_begin.o` | Standalone C-linkable Tower begin object |
| `pair/run/raw.log`, `pair/run/shared.log` | Same-process device identity, Vulkan trace, guarded bytes and validation for each lane |
| `pair/run/signed.log` | Observed signed results and R/RB traces using the recording loader |

From the extracted receipt, repeat the frozen pair on host 12 with:

```sh
PAIR_RESULTS=$(mktemp -d) bash pair/repeat.sh
```

The command hashes the raw result before launching the candidate and
rechecks it afterwards. Each trace must retain the same handles within
its process. Comparing across processes normalizes only the handle
values. The 12 count and guarded-buffer records are also compared
verbatim. The observed bytes had the same SHA-256 in both runs,
`ecabdc019adb56baf35e5cb30b8f787d22e735ace137710bb762ba0bb9d2e3da`
for the three-frame text extract. Each process reported zero validation
warnings or errors.

### Exact Draw diagnostic and link confirmation

Assignment `29adc0d6-1596-4a22-857b-45495a218a94` compared the finished
receipt at `ba98cc4a` with the supplied Draw contract. The old linked
fatal C test printed `tower_vk_command_begin_v1(cmd)` at line 22.
Tower `7a3c6ada81158031f6277eb02bb65b8361abe6fd` corrects that test
expression in `command_begin_checks.c`. The preprocessor preserves
the Draw spelling for the diagnostic and the Tower name for the external call.
The public header, implementation, object and DSO match the frozen pair.

| Injected result | Raw C diagnostic expression | Linked C diagnostic expression | Observed trace and exit |
| --- | --- | --- | --- |
| Reset −1 | `vkResetCommandBuffer(cmd, 0)`, line 29 | `draw_vk_command_begin_v1(cmd)`, line 24 | R, exit 1 |
| Begin −1 | `vkBeginCommandBuffer(cmd, &info)`, line 34 | `draw_vk_command_begin_v1(cmd)`, line 24 | RB, exit 1 |

These are the Tower fixture's source line numbers. The returning controls
also observed −4 at each stage. The clean rebuild reproduced all three
guarded frames on the same RTX 3090 and the four live-device fatal controls
exited 1. The prior intermittent shutdown signal remains open. Slot 12
exercised Khronos synchronization validation on the Tower offscreen caller.
Draw application linking, its validation output, displayed acquire/present,
including OUT_OF_DATE, and its guarded-clear fence ordering still need
Draw-side evidence.
