# Requested frames, Pong and Mandelbrot

Rendering owns the common platform API and its first two Playground applications. Draw owns adoption in its renderer. Both providers expose one requested frame at a time. Preserve GPU visibility, LOD selection, command generation, caller-owned passes and a single ordinary submission. The browser can reserve its next display callback while the current submission is in flight. Each renderer advances history at its own verified point in the submission sequence.

Tower baseline `83438234` has a WebGPU presenter that requests recurring callbacks, a native window module importing SDL, shared float vectors, and separate perspective, bound-color and indirect examples. New implementation, providers, examples, tests and tools use Tower. Call the browser and OS through their platform interfaces using existing or Tower-generated bindings. Use direct native APIs and add zero third-party dependencies. Existing SDL-based examples are migration inputs.

| Work | Owner or dependency | Observable result |
| --- | --- | --- |
| Frame requests, clock, fixed updates, browser and Linux providers | Rendering `bfefb909-f66e-4107-8504-9cc165df0ecb` | The [twelve-frame color loop](../scaffolding/examples/requested_frames/README.md) runs on X11 Present, a fractional Linux timer and browser rAF with one WebGPU submission in flight. Its fake clock checks both orders of display and completion. |
| Native Win32 timing, window and input | Windows `7e756b7c` and `f53b4c10` | Direct Win32 callbacks and the rational QPC schedule passed on the Intel station. The monitor-rate run used the 30 Hz fallback. [Measurements and replay](temporal-opcode-research-journal.md#win64-exact-rational-deadline-qualification). |
| Win32 Pong input | Windows `e978ba9b-fe2c-4869-bd95-5b60c5629f0d` | The Win32 pump delivered synthetic window messages to the shared Pong session. All 12 snapshots matched the independent simulation, including resize, focus release and reopen. [Commands and results](../scaffolding/examples/pong/WIN32.md) |
| Linux Pong input | Rendering `77112fc6-f86b-45a8-a68d-d3b9f33e2ada` | The X11 pump feeds PlatformInput into the shared Pong session. Ten native snapshots, seven fixed ticks and a reopened Present callback matched the replay on a headless X display. [Linux build and replay](../scaffolding/examples/pong/README.md#linux-keyboard-and-pointer-input) |
| Pong simulation, shared draw generation and renderer | Rendering `42ce7e2a-a840-4c63-a221-0a9d02fb67b5` | The [Pong renderer](../scaffolding/examples/pong/README.md) at `0c19fc1e` renders a fixed game replay on Vulkan and WebGPU. The live frame callback renders the moving game on WebGPU. |
| WebGPU indexed draw selection | Rendering `8e6fc4eb-c62b-4dda-b2a5-5e1aa7302226` | Give frame-based Pong the counted, individual indirect and CPU direct paths already exercised on Vulkan. Check device features and methods, the actual commands recorded, one submit and matching pixels. [Receiver measurements](temporal-opcode-research-journal.md#receiver-comparison-of-the-pong-draw-paths) |
| Platform input and live Pong integration | Rendering `c31a689d-c1d6-4b3d-b536-21ec5c99aad8` | The **Pong** catalog entry uses the focused platform input owner and requested browser frames. The editor supports retained script and ordinary project edits. Saved graphics demos reopen from the archive. [Build and controls](../scaffolding/examples/pong/README.md#playing-and-editing-pong) |
| Shared CPU/GPU Mandelbrot | Rendering `8d2d4792` (device and catalog checks complete), `b57fda87-a911-4c74-a690-4c2603eefa95` (canvas resize) | The [split example](../scaffolding/examples/mandelbrot/README.md) renders the same function on both backends and uploads the CPU pane. The catalog currently requests 321 × 128. The next task uses the actual backing size and redraws on a size or source change. Website publication awaits a successful main build. |
| Remaining native hosts and Draw adoption | Rendering supplies qualified providers and source pins; Draw integrates | Add the native macOS provider with the same one-shot and input tests. Draw replays existing native and browser capture fixtures on its normal build path. |

## Frame and input semantics

A request schedules one future callback and returns control immediately. Consume it before invoking the callback. A request made inside a callback schedules the next opportunity. Coalesce duplicate requests for one owner. A stopped, disposed or superseded world must never receive an old callback. A loop that supplies no further request becomes idle. Browser execution yields to the browser after each callback without Asyncify. Rendering may request the next opportunity before the previous submission completes; admit the next ordinary render only when both are ready.

Provide a monotonic high-resolution clock, elapsed durations, presentation timestamps and actual frame intervals. Default to the display rate where available. An explicit rate is a browser pacing hint. On native derive each deadline from an absolute origin and a rational rate, debit work already performed, skip missed presentation deadlines and keep processing input during waits. Use an interruptible OS wait or display synchronization. Measure deadline error, idle CPU and battery cost before enabling any short final spin. Document attainable precision and fallback when a display clock is unavailable.

The [shared clock library](../scaffolding/library/frame_clock.tower) computes deadlines and missed frame indices for rational rates. The Win32 frame pump uses it for requested and fallback rates. Physical timing from the first Win32 pump is recorded at `c6f1a626`.

Pong uses `fixed_catch_up` from the same clock library to turn each presentation delta into a bounded batch at 120 Hz. Tools can use `fixed_once` for an exact single step while paused. Support one exact step per requested advance and elapsed-time catch-up with several steps in one presentation. Expose minimum and maximum accepted elapsed time, maximum iterations, residual interpolation and discarded time. Test fractional rates, overrun, suspend/resume, a long stall, and independent worlds. Snapshot input once on the owner thread, distribute immutable per-step views to ECS jobs, drain before publishing render state, and fence destruction after outstanding callbacks, work and GPU submissions.

Expose timestamped device events and per-frame snapshots with held, pressed and released states; separate physical keys from text. A click or keyboard navigation focuses the canvas and shows a focus border. Only that canvas consumes its game keys and movement. Release held inputs on blur, disconnect or teardown. Preserve mouse position in canvas coordinates through resizing and display scaling. Include device IDs, mappings, axes, dead zones and reconnect semantics so controller sticks, D-pad, XInput, joystick, trackpad, touch and multiple contacts can be added incrementally.

### Draw compatibility checks

For camera motion, read `locked_dx` and `locked_dy` from `sample_input`.
They sum the primary pointer's original `movementX` and `movementY` while
this canvas owns pointer lock. Sampling consumes the sum. The absolute
`x` and `y` are backing pixels at sampling time. The existing `dx` and
`dy` accumulate backing-pixel deltas at each event's scale. Blur clears
pending motion. Guests that manually list Wasm exports include
`canvas_input_locked_motion` to receive locked deltas.

Draw keeps its left-click lock request, Escape release and right-click
action in the application. Its movement bindings also use A/D, E/Q and
left Shift, and R retries streaming. The shared canvas keyboard provider
currently forwards W/S and the arrows. Draw assignment
`e0e8017f-f908-51e5-ae16-a67b0cb560cd` owns island input integration,
including window-level input after Play. Draw's synthetic camera replay
passed. Trusted pointer lock, click and Escape still need an interactive
Windows run. [Input qualification and test-log correction](temporal-opcode-research-journal.md#windows-canvas-input-qualification-127873e3)

Use Draw `a1392fac95e6dbace7a17cf19afc92d6be0a04b1` as the application reference. The rows below specify checks for Tower's platform work and Draw's eventual integration. The movement caps belong to Draw's camera policy. Pong uses its own fixed-step policy. [Draw source revision](https://github.com/TrevorSundberg/draw/tree/a1392fac95e6dbace7a17cf19afc92d6be0a04b1)

| Owner | Action and expected observation |
| --- | --- |
| Browser Play adoption (Draw `1a6d8834-9d38-5bdb-8c43-c1cb95ba7554`, Tower provider `bfefb909`) | Reserve the next display callback before asynchronous frame work. Exercise both arrival orders for the display callback and GPU completion. The ordinary frame submits once. Flip history parity after completion and before admitting the next render. Preserve the extra tree prewarm submissions. Check pause/resume, resize invalidation and device loss. [Browser frame loop](https://github.com/TrevorSundberg/draw/blob/a1392fac95e6dbace7a17cf19afc92d6be0a04b1/web/renderer.mjs#L1439-L1553) |
| Platform input and Pong (`c31a689d`) | Test focused absolute motion for Pong and optional captured relative motion for Draw. Accumulate captured deltas across events and consume them once. In Draw a captured right-click uses the center; an uncaptured click uses the clamped canvas rectangle. Blur clears held keys and pending deltas while playback can continue. Replay the native sequence with motion `(−9,+14)`, a centered right-click, repeated Escape, a first nonrepeat Escape releasing capture, and focus loss clearing keys and modifiers. [Browser input](https://github.com/TrevorSundberg/draw/blob/a1392fac95e6dbace7a17cf19afc92d6be0a04b1/web/renderer.mjs#L1249-L1311) |
| Native providers and Draw adoption | At Draw's poll boundary, exercise refusal (`-2`), quit (`-1`), defer (`0`) and render (`1`). After one completed render and resize, the final poll returns `-2`. Assert one render attempt, one completed render and one resize across the entire run. Keep the clock monotonic and retain Draw's 50 ms browser and 100 ms native movement caps at the application boundary. Implement the native provider in Tower against the OS. [Native frame loop](https://github.com/TrevorSundberg/draw/blob/a1392fac95e6dbace7a17cf19afc92d6be0a04b1/tower/frame_loop.tower#L61-L118) |
| Draw Vulkan adoption | Defer at zero extent. Wait for the previous fence before rotating the relevant histories. An out-of-date acquire can return before the fence is reset. A successful submit advances the previous camera, history validity and index before present. Suboptimal or out-of-date presentation requests resize. Exercise acquire and submission failures separately. [Frame preparation](https://github.com/TrevorSundberg/draw/blob/a1392fac95e6dbace7a17cf19afc92d6be0a04b1/tower/frame_preparation.tower#L28-L50) · [Submission](https://github.com/TrevorSundberg/draw/blob/a1392fac95e6dbace7a17cf19afc92d6be0a04b1/tower/scene_frame.tower#L68-L152) |

## Examples and release evidence

Pong and split Mandelbrot share one site release dependency. The compiler
manager owns the first-edit object budget repair under
`40bb3891-6874-430c-aacd-a9a2bbfd50ef`. Use the first scheduled Jenkins
build containing its published repair. Verify that site packaging passes,
the build succeeds, and the hosted revision and archive digest match that
build before marking either example live.

Pong uses W/S or arrow keys against a simple computer opponent. Mouse movement snaps the paddle to its position once per movement; subsequent keyboard input works while the pointer is stationary. A compact scene record supplies geometry and authored float colors. Use named color constructors and real `f32_2`, `f32_3` and `f32_4` values in checked shader and CPU code. Packed integers belong at a format boundary. Track operators and swizzles with Compiler; independently verify their CPU, SPIR-V and WGSL representations as each becomes available.

The [Pong simulation](../scaffolding/examples/pong/game.tower) advances once per fixed tick. The input provider supplies a signed axis and a pointer-motion edge. The renderer reads the resulting ball and paddle positions. The [Mandelbrot kernel](../scaffolding/examples/mandelbrot/fractal.tower) defines the coordinate map and color shared by both panes.

For vector arithmetic, import `library.float_vectors`. Write a motion update as `vec_add(position, vec_scale(velocity, dt))`, with `dt: f32`. The two- and three-lane types expose `x, y` and `x, y, z`. The four-lane type exposes `r, g, b, a`. Mandelbrot uses `rgb(...)` to return an opaque `f32_4`. The current checker rejects whole-vector `+`, vector-scalar `*` and multi-lane field expressions such as `.yx`. The named functions have checked CPU, SPIR-V and WGSL fixtures. Use those fixtures to qualify changes to the example shaders. [Vector fixture](../scaffolding/tests/fixed_float_vectors.tower) · [Published Linux shader compiler](https://raw.githubusercontent.com/TrevorSundberg/tower/5bf2d80af2d575c3a83e94e83a0260e10a5e69e6/distributions/tower-float-vectors-8e5ef5d4-linux-x64.tar.gz)

A single Tower command producer describes the quads. Dispatch it as compute for counted multi-indirect or separate indirect commands; execute the same source on CPU for direct calls. Select using reported capabilities and allow a forced path for comparison. Keep this selection independent of ordinary/compact buffer layout. Compare records and pixels under each forced path, zero draws and capacity limits; verify that the GPU paths do not need a command readback. Measure compilation, allocation, recording and GPU time on one identified adapter after the pixels pass. Reuse checked declarations and common lowering wherever outputs and execution semantics agree.

After the draw paths agree, compare the current expanded mesh with one reusable indexed quad and per-instance scene data. The current browser upload supplies four XY pairs, four light values and six indices per quad. Measure actual upload bytes, CPU preparation and GPU time on the same scenes. Cover adapters where indirect first-instance addressing is unavailable. Keep the clear color readable as an `f32_4` at the call site and pack it at the provider boundary.

Mandelbrot samples the center of each pixel on an aspect-correct complex plane. Run the shared mapping, escape loop and palette on CPU for the right-hand texture upload and in the GPU shader for the left. Test odd-sized panels, row pitch, resize and zero extent. Compare pixel centers and known interior/exterior points; document any boundary rounding differences. Verify CPU upload and GPU dispatch independently.

Both live examples must support edits through retained dynamic imports and ordinary imports that rebuild the program. Edit and restore vertex, fragment and compute suppliers, check changed module bytes and output, preserve the last good frame on a rejected edit, and drain old callbacks following a successful reload. Release acceptance includes native Vulkan and actual browser WebGPU readbacks, focus/input checks, Jenkins on the containing main revision and a matching hosted archive.
