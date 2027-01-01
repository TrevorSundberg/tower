# Graphics timestamp qualification

## Related work on Temporal observations

Under the [proposed provider contract](temporal-opcode.md#external-call-decisions),
an application that reads a timestamp depends on its completed query,
submission and period. Reusing pixels does not entitle a new submission
to an old timestamp. Keep profiling clocks outside guest dependencies
when the guest cannot observe them.

For the [always-on experiment](journal/2026-12-31.md#always-on-temporal-and-external-providers),
measure recording and repair on the host separately from submitted GPU
work and the wait for readback. Count reused, submitted and cancelled
work separately. A skipped pass has no new device duration to report.
Verify the image alongside the timing as in the original fixture below.

## Original qualification

The portable frame contract lives in `scaffolding/library/graphics/timestamp_range.tower`.
A frame owns a timestamp set. An armed render or compute pass records distinct,
previously unwritten begin and end indices. A resolve accepts only written indices,
requires an eight-byte timestamp payload and a 256-byte destination alignment, and
preserves pass order. Readback reports ticks and the provider period, rejecting
backwards timestamps. Vulkan, browser WebGPU, D3D12 and Metal expose the same
entry points. D3D12 and Metal host-double tests exercise query creation, boundary
writes, resolve and readback state transitions. The Vulkan offscreen fixture checks
completion, ordered timestamps and the pixel digest.

On December 10, 2026 the Vulkan fixture selected an NVIDIA GeForce RTX 4060 Ti
with NVIDIA driver 620.73.04. The fence signaled, validation diagnostics were
zero, four timestamps were ordered, and the 1,296,000-byte RGBA8 frame SHA-256
was `e98131bb0d205c7e4b198feca209cb9d8b6aa3ba0f9d40b553dbbcd42b189b9d`.
The separate llvmpipe LLVM 15 Mesa 22.3.6 run produced the same digest as the
software reference. Hardware timing is accepted only with that on-device pixel
check. Chromium's WebGPU path selected the NVIDIA adapter, reported four ordered
values and presented `f59136ff` and `112233ff` pixels. Windows x64 and Apple
arm64 objects were cross-built and inspected as COFF and Mach-O. Native D3D12
and Metal device runs were not available on this Linux host.

The candidate was rebased onto the current `origin/main` before qualification.
The release scheduler experiments and unrelated compiler/browser edits from the
previous broad candidate remain in a private stash and are excluded from this
focused graphics increment. They repeatedly exceeded the local 15-minute gate
in unrelated browser compiler cases. This tree keeps the complete documented
Jenkins recipe and the graphics contract tests.
