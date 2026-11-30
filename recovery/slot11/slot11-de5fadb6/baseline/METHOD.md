# Public Draw island, host 11

Draw's public kinmen-build.json identifies 7be8d020b07454789195427588712c72ee465637
and records the deployment archive digest 729de655fba0b3d101fd8b40944cd729fba729c9b1a5a32cd1a6bcd4d1f016d8.
The archive digest is a publisher declaration. The independently verified
inputs are the 325 files in build-info.json, totaling 477,698,462 bytes.
Their names, lengths and SHA-256 are in that record. Public origin was
https://trevorsundberg.github.io/draw/. The browser served the verified files
over loopback. The Tower arm's CDP rule matches only the exact draw.wasm URL.
The immutable files include boot.mjs, renderer.mjs, streaming.mjs, nuclear.mjs,
all WGSL, texture/geometry packages, manifest and HTML. The browser's Wasm
receipt comes from Network.getResponseBody at Network.loadingFinished, with a
second independent digest on the bytes consumed by WebAssembly.instantiate.

Controlled arms use Chromium's fixed V8 random seed 41011 and Draw's own
manual, full, dayHour=12 and dayCycle=0 controls. No explosion is requested.
Full streams every tier before Play, with no progressive fade in the measured
frames. The browser observer reads the same instance the unmodified renderer
received. draw.setCamera seeds the manifest's five floats and calls web_reset.
The renderer initially seeded eight TAA floats from manifest.json. Six calls
to draw.render pass explicit now=1000+16*i milliseconds and fixedTime=2+.016*i
seconds. The page clock is held at 1000 during loading and the Play click.
During the three timestamp reads in each controlled frame it returns the
frame start, frame start and frame end (+16 ms). The harness checks the read
count. This also controls the FPS value that the previous frame feeds to
web_update and the visible HUD. The controlled 63 FPS label is synthetic.
No screenshot pixels, inputs to shaders, indirect count fields or spans were
rewritten for the comparison. GPU-side scheduling and hardware timestamps
remain real. The observer records the actual trusted page events.

A frame checkpoint awaits renderer.mjs's frame promise, which submits its
command buffer and awaits queue.onSubmittedWorkDone before incrementing the
counter. draw.snapshot then copies indirect counters to a mapped readback
buffer. Only afterward does CDP capture the complete viewport PNG. The
manual loop is stopped between captures. Live checks restore the real clock
and resume animation. A live screenshot can be taken at different simulation
times, and GPU-driven work and HUD can differ. Its raw pixels remain in the
packet. The compact device profile and software fallback were not requested.
One browser runs at a time. Per-process GNU time max RSS is not a simultaneous
browser-tree measurement. No shader-level timer is treated as an end-to-end
camera benchmark.

The independent ABI driver calls the actual exports with the same manifest
camera/TAA, imports Math.sin/cos/tan and compares the four pointed-to spans
after the seed, reset, each of 32 seeded move/look updates and two resize
resets. It includes forward, strafe, vertical and shifted speeds. Relative
addresses may differ by module layout. Its replay inputs and raw outputs are
retained per arm. This driver does not submit GPU work. Browser captures
provide the on-device observations.
