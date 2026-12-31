# Pong rendering

The browser integration can keep one `Game` from `game.tower`, call
`tick(&game, controls)` at 120 Hz, then call
`record_pong(frame, &game, MaxQuads)` from `webgpu.tower`. The caller owns
the frame, supplies a pointer edge on the first tick after actual movement,
and presents once. Positive axis and pointer Y point up. The independent
`browser.tower` entry renders a fixed 480-tick replay at 320 × 192.
The Linux `vulkan.tower` entry renders the same inputs to RGBA8 offscreen.

Each visible paddle, ball or digit segment is a `Quad` with a center,
half-size and color. The CPU projects those records into two bound vertex
streams, signed 16-bit XY and a float light value, and a uint16 index buffer.
Four vertices and six indices describe each quad. The vertex shader varies
clip W with depth. The fragment shader shades the perspective-interpolated
light into a linear `f32_4` at fragment output location zero. These are
expanded per-quad attributes. The current browser
vertex-stream ABI has no instance-rate field.

`commands.tower` contains the single checked CPU/compute producer. A 128-byte
range supplies requested count and capacity. A device invocation writes the
clamped count at byte zero and tightly packed 20-byte indexed arguments
starting at byte four. Record *i* draws six indices at first index *6i*,
one instance, zero base vertex and zero first instance. The device feeds
draws directly. Diagnostic copies follow the render pass in the same submit.
Vulkan selects counted multi-indirect, individual indirect or CPU direct from
the selected queue and enabled features. WebGPU records individual indirect
on the frame provider. Its optional counted multi-draw belongs to a separate
caller-pass provider. The frame provider exposes no direct indexed draw.

## Linux keyboard and pointer input

The simulation console opens an X11 window and reports the paddle, ball and
score in the terminal. Click the window to focus it. Use the physical W/S
positions, Up/Down, or move the mouse to position the paddle. Close the
window to exit. Vulkan and WebGPU rendering have their own entries.

Build from the repository root on x86-64 Linux with the development bootstrap,
LLVM 19, the Linux target SDK and the X11 libraries used by the requested-frame
example. The replay also links the system XTEST library.

```sh
rules="$PWD/scaffolding/examples/pong/linux.mk"
mkdir -p build/pong_input
make -C build/pong_input -f "$rules" all
build/pong_input/linux_main
```

Run the replay on a dedicated X11 display with XKB, Present, XTEST and a US
keymap. The fixture injects key and button events, changes focus and moves
the pointer. On this slot a private TigerVNC X server provided that display.
With `DISPLAY` and `XAUTHORITY` pointing to it, run either the full input
check or the already-built replay.

```sh
make -C build/pong_input -f "$rules" check
timeout 10 build/pong_input/linux_checks
```

Expect five platform tests, six game tests and a native receipt for ten
input snapshots, seven fixed ticks and a fresh window lifetime. The replay
sets deterministic timestamps for the ten scripted callbacks. A separate
held-W update on the reopened window uses the actual Present callback
interval. The shipped adapter reads physical XKB key names on map and uses
detectable autorepeat. Opposite directions cancel. Focus loss and unmap
release held keys and motion retained by a zero-step frame. The native
core pointer reports client pixels and X server event times in milliseconds.

## Build and compare

From the Tower root, with LLVM 19, its Linux sysroot, Vulkan loader, SDK tools,
and Khronos validation layer installed:

```sh
root=$PWD
kit=$root/build/pong-compiler
out=$root/build/pong-output
bash playground/scripts/build_linux_x64.sh "$kit"
mkdir -p "$out"
make -C "$out" -f "$root/scaffolding/examples/pong/Makefile" \
  TOWERC="$kit/tower" CC=clang SDK="${VULKAN_SDK:-/usr}" \
  SYSROOT="${TOWER_SYSROOT:-/}" all test
cd "$out"
for sample in start replay limited empty; do
  for path in auto multi individual direct; do
    PONG_SAMPLE=$sample PONG_PATH=$path PONG_OUTPUT="$sample-$path.rgba" ./pong || exit 1
    cmp "$sample-auto.rgba" "$sample-$path.rgba" || exit 1
  done
done
```

The Makefile also accepts absolute `VULKAN_LOADER` and `ATOMIC_LIBRARY`
paths for a separate sysroot. Both application roots import the stage
requests. Their compiler-emitted depfiles include the resolved shader sources.
The native executable also tracks the selected link libraries and runtime.

Serve and replay yield 15 and 11 quads. Limited and empty capacities yield
two and zero. The independent CPU raster check covers all 61,440 pixels.
Clear, alpha and coverage are exact. RGB interpolation allows one UNORM8
step on covered pixels. Device-to-device comparisons use the complete byte
stream. Replay on the RTX 4060 Ti with 620.73.04 has SHA-256
`5e9e6ed5b99663bc75561638484941ce269da9e593416bd0a342221e2bb83c88`.

For the retained compute regression, use `live_check.tower` as the root of
a `webidl-live-indexed-compute-v1` project containing `commands.tower` and
`webgpu_commands.tower`. Execute once, change the instance count store from
one to zero in `commands.tower`, execute, restore it and execute again. The
same service accepts revisions 1, 2 and 3. The fixture checks all 44 returned
bytes on each submission. The ordinary rebuild uses the game roots for
vertex, fragment and command edits. Each edit has a corresponding full-image
comparison and a byte-identical restore in the assignment evidence.

## Playing and editing Pong

Select **Pong** in the Playground project picker. Click the court or Tab into it
to focus the game. W/S and the up/down arrows move the left paddle. Pointer
motion places the paddle at the pointer's backing-pixel position. Tab leaves
the court and releases held keys. Stop freezes the last completed image.
Play resumes the session. The frame player runs WebAssembly and WebGPU.

The **Build** selector exercises two paths through the editor.

- **Script import** checks the selector in `play_script.tower`. In
  `live_commands.tower`, change `output[base + 1] = 1` to zero. Each draw
  then has zero instances and the court clears. The compiler checks the
  selected producer, and the device validates the replacement pipeline.
  The running game can accept that edit when its checked application does
  not import the edited module and the other inputs still match.
- **Ordinary project** recompiles `play.tower` with its imports. Change
  `color.g` to `0.0` in `shading.tower` to remove green from the court
  geometry, or halve the multiplier on `clip.y` to compress it vertically.
  Rejected source leaves the last completed frame visible.

The catalog seeds the ordinary and script command modules from the same
source bytes. They are separate editable files in a project ZIP or browser
save. In Git `live_commands.tower` is a copy of `commands.tower`, and the
check compares the two. Three former examples live in
`archived-examples.json` for saved projects and regression runs.
`examples.json` contains the current picker seeds.

For the focused native tests, generated binding comparisons and standalone
browser fixtures, use the same LLVM 19 tools as above and the registered
LLVM submodule. The build directory must be outside the source directory.

```sh
root=$PWD
out=$root/build/pong-input
mkdir -p "$out"
make -C "$out" -f "$root/scaffolding/examples/pong/input.mk" \
  TOWERC="$root/build/pong-compiler/tower" check gpu
cp "$root/playground/dist/tower-llvm.wasm.gz" "$out/"
python3 -m http.server 8080 --bind 127.0.0.1 --directory "$out"
```

Open `/play.html` for the standalone script editor, `/play.html?profile=ordinary`
for the ordinary compiled game, or `/input.html` for two independent Canvas2D
input owners. Use the LLVM reactor from the verified release or the same
source build. Production packaging builds `frame-math.o` from LLVM compiler-rt
for optimized wasm32 checked clock products. With the full Playground served,
the normal Chromium regression is:

```sh
cd playground
TOWER_TEST_URL=http://127.0.0.1:4173 npx playwright test \
  --project=desktop --grep 'Pong retains its checked script'
```

The DOM provider currently feeds physical keyboard keys and the primary
pointer into each focused owner. The Tower snapshot API also accepts a
controller ID, connection/loss, timestamped stick axes, a dead zone and
D-pad edges. Controller events are exercised by Tower fixtures. Browser
Gamepad polling, multiple simultaneous touch contacts and trackpad gestures
remain extension points. The optional pointer-lock path uses the focused
canvas and releases it on cancellation or blur.
