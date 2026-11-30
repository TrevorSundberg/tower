# Nested returning Tower fragment on rendering slot 12

The acceptance check passed. The existing Linux window drew three regions
from an ordinary checked Tower shader on the selected physical GPU. Every
captured RGB triplet matched both the independently specified color and the
linked native Tower function. The one-literal edit changed every orange
pixel to green and preserved every blue and ivory pixel.

| Position | Original RGB8 | Edited RGB8 | Pixels at 720×450 | Pixels at 511×293 |
| --- | --- | --- | ---: | ---: |
| x < y | 20,100,180 | 20,100,180 | 101025 | 42778 |
| x > y | 225,84,40 | 24,170,90 | 222525 | 106652 |
| x == y | 255,255,224 | 255,255,224 | 450 | 293 |

The packet includes full desktop crop and window RGB/PNG, original XWD,
native CPU RGB, full GFXReconstruct captures and JSONL, device-selected
window logs and extracted shader files. Each size has exactly three colors.
The count of changed bytes was 667575 at the original size and 319956 after
resize. The independent checker detected a control where both diagonal bytes
were identically corrupted. gpu/observe.log records that expected rejection.

## Pipeline and compiler

The device was NVIDIA GeForce RTX 3090, UUID cd3d9791fe794e0b3ec29fc16b74d31c,
driver 565.57.01, Vulkan 1.3.289, graphics/present family 0. X11, FIFO,
B8G8R8A8_UNORM. Three launches each submitted, drew and presented 360 frames,
including a live odd-sized resize, with two successful vkDeviceWaitIdle
calls per launch. The trace checks verify module IDs 8 and 9 in both pipelines
(19 and 28), every bind/draw and submit of command buffer 7, success of
present and retirement. Khronos synchronization validation produced zero
warning/error diagnostics. The package window SHA-256 is
e7f323f4a9237a186a443d0a42a2c3dd8f90f137e5d2e972b197e4a0efef5e73.

| Extracted module | SHA-256 |
| --- | --- |
| Vertex, all launches | 3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7 |
| Fragment, original | bd6ae9e15a9023ba0b3c450c1bf8cc8b9a74b0b619a426f152d81215dd3fa58c |
| Fragment, edited | 335b6b27084623e4f29677199eec84962adbc941c4bd17139fa4ded349380273 |
| Fragment, two nested arms | b200f7c0bba0ef6d8d1f221e90f556ffa39da40b6539dae0e2f7fc46958a31c5 |

The ordinary driver at jobs 1 and 4 reproduced all three extracted fragments
and spirv-val accepted them for Vulkan 1.1. In the baseline disassembly
the inner Phi joins blocks 29 and 30 at 28. The outer Phi takes the blue
value from 25 and the inner result from 28. The two-arm stress shader's
outer Phi receives both inner results from 30 and 35. gpu/*.edges and
gpu/*.verified identify the incoming branches, values and predecessors.
The compound predicate in checks/order.blocks emits the full left operand
before the right, inside the selected arm. The original compiler rejected
the new input. Seven old modules compared byte-identical at both widths.

The checked graph walker scopes bindings by declaration identity and restores
the incoming prefix after an arm. The new example repeats the name shade in
all three paths. A nested scope leak reports the unknown local. The previous
valid nested regression now compiles. The CLI suite rejects nested extern
calls, an unsupported nested predicate, missing nested returns, a nonreturning
arm and invalid signatures with its prior SPIR-V and depfile intact. Raw
diagnostics and source/destination checks are under checks/ and cli/.

## Same-host observations

Fresh processes pinned to 4–7 on AMD EPYC 7282 (16 cores, 32 hardware threads,
quota 15.36), Linux x64, LLC and OS page cache shared with other tenants.
One warmup and three timed samples, no build jobs running during the final
sequential comparison. Small is the previous conditional shader. Larger
adds compiler.units.entities. Both use identical explicit language sources,
Vulkan 1.1 assembler/validator and checked 732-byte output. CPU fields in the
raw TSVs give user and system seconds, followed by peak KiB and process
context switches.

| Input / jobs | Median wall, before / after (s) | Median user, before / after (s) | Max RSS before / after (KiB) |
| --- | --- | --- | --- |
| Small / 1 | .30 / .30 | .23 / .23 | 72564 / 72160 |
| Small / 4 | .34 / .34 | .28 / .29 | 77328 / 77412 |
| Larger / 1 | 1.62 / 1.62 | 1.31 / 1.33 | 259556 / 259124 |
| Larger / 4 | 1.54 / 1.52 | 1.62 / 1.63 | 264560 / 264748 |

Serial heap peaks small were 20329308/20329244 bytes and larger were
209900188/209900124. The candidate's nested shader took median .30 s at
one job and .34 s at four. Clocks and tenancy were uncontrolled. These are
compiler timings. The capture measures presented RGB only.

Both stock sanitizer builds completed 78 build actions. The link maps
select runtime-allocate.o and the pthread tower_work_host.o. Their IR shows
instrumented memory accesses in fragment_body, fragment_sequence and
fragment_selection. ASan/LSan and TSan each completed six ordinary compiler
cases with no finding. Each ran the two positive nested cases and one
negative nested extern case at both widths. The latter preserved the
source, SPIR-V and depfile. TSan also encountered 40 personality startup
failures, recorded separately by exit and stderr. The stock configurations
omit source-level UBSan. Vendor internals, other backends, physical scanout,
alpha and GPU performance were outside these checks.

## Inputs and review

The implementation commit is 7ea688b546003aab4b7ee0d0795ad56efde3529f.
The verified source bundle tip is fe36feb7f0eb0f36a1d597779a3add3a68449322.
Its only prerequisite is 464a84517fc294159538272da52d0b0e82c0d758. All nine
manifest members and three outer archive receipts verified. The exact kit,
three prerequisite bundles, retained comparator bytes and dependency receipts
are under inputs/. The historical guarded 2×2 fixture was checked against
3dd5f11f and its retained Quadro transcript. Those files are absent from the
reviewed rendering tree. The inherited checkout and worktrees were preserved.
The rendering coordinator owns review and publication.

RUN.md contains build and replay commands. checks/bundle.log verifies the
bounded bundle in a second checkout reconstructed at the assigned base.
The implementation journal records the raw command failures and corrections,
including the old seed comparison, missing source import roots, emit option
spelling and histogram tool name. checks/unit-first.log and attempt1/ retain
the original diagnostics.

The clean second checkout used a distinct empty cache mapped to the original
build paths in PRoot. Its documented bootstrap build completed 51 actions.
The driver SHA-256 on both builds was
76263eb6c4cfbfec293a653eb1703c5f2fa9518d8bc1600da06fff55c23e7be7.
The complete adjacent share directory compared identical. The replay
compiler reproduced all three device-bound fragments at jobs 1 and 4.
commands/replay.sh and checks/replay.log contain the invocation and results.
