### RGBA8 readback format requirement on slot 12

The clear and counted openers in the published rendering SDK at
`2c6d3db36feaa21176a523ac101149787ec038db` repeat one driver query.
The internal readback helper keeps its signed result and tests only width,
height and sample bit one. The public image preflight also checks depth,
mip levels and array layers. Reusing its verdict would change acceptance.
Counted strict mode still returns after physical selection and before this
query. Clear and counted continue into their own feature chains.

The selection recorder exercises the actual openers with a selected handle
and an ordered sequence of driver calls. It supplies equal width and height,
zero depth/mip/layer limits, and extra sample bits on success. For each
opener it separately shortens width and height, removes bit one while
leaving another bit set, and overwrites the temporary properties on a
signed query error. Its earlier strict, feature and queue cases remain in
the transcript. Job `e9dc5d29-c8a2-4e2e-9a00-12ec37d6a46d` compares the
results to the sealed queue-family packet from job
`621e9941-f584-4ea0-a659-8a687095645a`.

On the discrete RTX 3090 (driver 565.57.01, Vulkan 1.3.289, family 0,
queue 0), raw and SDK clear returned the same 32 bytes as the sealed
predecessor. Raw and SDK counted and the argument fixture returned the
same 112 bytes. Each successful run signaled its fence and counted zero
validation warnings or errors. The explicit and external validation
routes passed. Forcing the layer reproduced two loader warnings and exit 1.
Index 1 and strict Draw were actual refusals. The hardware accepted RGBA8.

Each recorder call used the selected physical handle, format 37, image
type 1, optimal tiling, usage 17, flags 0 and a writable properties slot.
The new cases and the earlier feature, family and strict refusals produced
identical output when linked against the parent and candidate. In all
five application entries, injecting a format return of −11 after writing
the output released the installed messenger, then its instance, with
no feature, family, device or queue access. The original allocation and
clobbered-device-create faults and the success and post-create cleanup
checks also passed. These fault paths were simulated.

The one-job Linux x64 build used the pinned compiler, LLVM 19 and Debian 12
startup objects. The rebuilt SO, DLL, import library and application import
lists matched the sealed packet. The clean Win64 link produced both Tower
and CRT startup PEs with five SDK imports and both two-import controls.
Slot 11 owns Windows execution. The independent guarded CPU layout and the
fixture source hashes were checked at `3dd5f11f`, whose parent is `a580e70a`.

Measurements used one process and one queue at a time on the same EPYC 7282
(32 logical CPUs, 15.36 CPU quota). After an initial pair, seven warm pairs
alternated order. Median wall seconds were 0.30 for both clear entries
and 0.31 for both counted entries and both successful argument modes on
each revision. Raw clear median peak KiB was 91,592 before and 91,808
after. Raw counted was 94,652 and 94,860. Timed separately in otherwise
identical builds, the format query and successful predicate took median
microseconds of 7.39/6.98 raw clear, 7.49/7.12 SDK clear, 7.30/6.94 raw
counted and 7.07/7.18 SDK counted (before/after). Each pair's ranges
overlap. Clear made two Tower allocations (152 cumulative bytes, 144 peak)
and counted made five (3,376 cumulative, 1,752 peak), all freed. Raw
wall/user/system and peak RSS samples, the query interval and the one- and
four-job compilation measurements are in the assignment archive.

Mesa llvmpipe 22.3.6 (LLVM 15.0.6) separately reproduced all five guarded
outputs on family 0, queue 0, with signaled fences and zero validation
messages. The first software harness expected the raw entry's fence text
in SDK clear. Its trace records exit 0 from the application and exit 1
from the text check. The corrected check accepts each original spelling.
The first recorder compile also caught an incomplete match in the test.

LLVM ASan reproduced the recorder transcript with leak detection and the
five hardware outputs with address checking. Full-process LSan on raw
clear reported 3,511 bytes in eight allocations with validation-layer
stacks on both revisions. The TSan recorder and four pthreads running
eight 29-case passes each completed. Full-driver raw TSan faulted after
entering main on both revisions. The logs distinguish those faults from
the container's pre-main personality failures. The link maps and
instrumented query call sites are in `san/`. The pinned Tower toolchain
has no source-level UBSan pass. Replay from the unpacked packet with
`bash commands/replay.sh TOWER_READER NEW_DIRECTORY SEALED_621E9941_ARCHIVE`.
