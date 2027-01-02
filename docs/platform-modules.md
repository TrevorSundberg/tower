# One program for every platform

A program that opens a window, reads files, plays sound or starts other programs
imports library modules that name no platform. The build target selects the
backend. The same source builds for Windows x64, for Linux, for macOS and for a browser page.

```tower
import tower;
import library.program;
import library.window;

var window: Window* = null;
fn start(context: void*): bool {
    var options: WindowOptions = {title: "Example", size: {960, 540}, ..default};
    window = window_open(&options);
    return window != null;
}
fn frame(context: void*, now: ProgramFrame*): bool { return !window_status(window).close_requested; }
fn stop(context: void*): void { window_close(window); }

var program: Program = {start: start, frame: frame, stop: stop, frame_rate: 60, ..default};
program_run(&program);
```

Build the window example from the repository root with a native compiler.

```sh
tower example.tower --providers scaffolding/host/targets.tower -o example
```

`library/program.tower` imports `selected_provider`, and
[targets.tower](../scaffolding/host/targets.tower) binds that name to
`host/target_NAME.tower` for the target. Import a contract from `library`, never a
file from `host`. Supply the same catalog to `--test` and `--list-test-files`
when a test imports `library.program`. The selected module belongs to the
test program. Provider declarations in the catalog stay in the compiler.

The interfaces have to fit a page. A program gives a frame callback and never holds
the main thread. Files can finish loading in a later frame, the device pulls the
sound, and there may be no threads.

## Program, clock, threads and processes

- `program`: start, frames at a chosen rate, end, arguments, printed text, and
  `program_alert` for the person in front of the screen. A plain tool calls
  `program_exit(status)`.
- `clock`: nanoseconds that never go back. `threads`: single long-lived threads, such as
  a decoder. Use a work pool for parallel jobs.
- `child_process` starts programs on Linux, Windows and macOS.
  A browser page cannot start a child process.
- `loopback`: a stream of bytes to another program on this computer. No other computer
  can reach it. A page has none.

### Child processes

Build the example with `tower tool.tower --process -o tool` or run it with
`tower --run tool.tower --process`. Both the released and source-built
commands select the provider for Linux x64 or Arm64, Windows x64 or macOS
x64 or Arm64. Linux uses the target system's `libc.so.6`.
The macOS provider uses `posix_spawnp`.

The native driver also accepts `--providers` for a complete host catalog.
If the catalog supplies child processes, omit `--process`. The two options
are mutually exclusive.

Give the executable and each argument as separate UTF-8 strings. The last pointer
must be null. Windows passes the strings to CreateProcessW with Microsoft CRT
quoting. An absolute executable path avoids differences in the platform search order.

```tower
import tower;
import library.child_process;

var child: ChildProcess = default;
var args: u8*[3] = {"git", "--version", null};
if process_start(&child, &args[0], "build.log") && process_wait(&child) {
    print(child.status);
}
```

`process_start` replaces the log. `process_start_append` appends to it. Both
write standard output and standard error there. A null path inherits the streams.
A missing executable has status 127. Do not copy a live child. Use
`process_ended` to poll, `process_wait` to block, or `process_wait_any` on
an array of 1 to 64 children to collect one by index. An index equal to the
count means an error. Remove finished entries before waiting for others.
`process_stop` requests termination of that child alone. Always collect the
child afterward to release its native resources.

`process_open` takes `ProcessOptions`: the folder it runs in, its environment, a file
for its input, separate files for output and errors, and `tree`. A program that is
opened as a tree owns everything that it starts. All of it ends when the program ends,
when it is stopped, and when the program that opened it goes away. `process_usage` tells
the processor time, memory and written bytes of the whole tree while it runs, and
`child.used` has the final figures. `process_environment` makes an environment out of
this program's own one.

`computer` tells the system, the threads and the memory of the computer.

### Tools without a window

The [native archives](native-download.md#the-archives) include the backends for
command-line tools in `share/tower/host/`. Today's portable GitHub release
does not accept `--providers`. Its `--process` option supports child processes but does not provide
`library.file_system`.

Choose the catalog for the **output target**, even when building on another
system. Omit `--target` to build for the computer running the compiler.

| Output target | Catalog |
| --- | --- |
| Linux x64 (`linux`), Windows x64 (`windows`), macOS Arm64 (`mac-arm`) | [tool_targets.tower](../scaffolding/host/tool_targets.tower) |
| Linux Arm64 (`linux-arm`), macOS x64 (`mac`) | [tool_targets_next.tower](../scaffolding/host/tool_targets_next.tower) |

Save [hosted.tower](../distribution/checks/hosted.tower) beside the unpacked
`tower/` folder in a new directory. The tool replaces `numbers.bin`, reads
back three bytes including a zero, and prints `42`. It imports
`library.program` to select the backend for `library.file_system`.

On Linux x64, build and run the tool, then build a copy for Linux Arm64.

```sh
./tower/tower hosted.tower --providers tower/share/tower/host/tool_targets.tower
./hosted
./tower/tower hosted.tower --target linux-arm --providers tower/share/tower/host/tool_targets_next.tower -o hosted-arm
```

On Windows, use `./tower/tower.exe` and run `./hosted.exe`. No Windows SDK
is needed. From a checkout, give the native compiler the same catalog name
under `scaffolding/host/` instead. Both catalogs include child processes,
so omit `--process`.

### Sharing a catalog across units

The native compiler can select the host once for an executable built
from several files. For example, save this entry as `main.tower` beside
the unpacked `tower/` folder.

```tower
import tower;
extern fn say(text: u8*): void;
say("42");
```

Save the implementation as `say.tower`. Only this unit needs the host
provider. Its `library.program` import brings in `selected_provider`.

```tower
import tower;
import library.program;

export fn say(text: u8*): void {
    program_print(text);
}
```

Build and run both files together on Linux x64. The program prints `42`.

```sh
./tower/tower --run main.tower --unit say.tower --providers tower/share/tower/host/tool_targets.tower
```

Each unit compiles its own imports. Keep a provider that exports symbols
in one unit and call those symbols through `extern` declarations elsewhere.
Importing the same exports twice causes a duplicate symbol error at link
time. Additional units follow the [library initialization rules](tower.md#module-variables-in-a-library).

### Run a test against the installed file provider

After running the file tool above, check its output in a separate process.
The `test()` in [hosted.tower](../distribution/checks/hosted.tower) reads
`numbers.bin` and checks all three bytes. It leaves the file in place.
With a [native kit](native-download.md), use the catalog for the computer
running the tests from the table above. For example, on Linux x64 run

```sh
./tower/tower --test-native hosted.tower --providers tower/share/tower/host/tool_targets.tower
```

The compiler finds the reporting object and allocator alongside its own
executable and reports `1 test passed` on stderr. Change one byte in
`numbers.bin` and run the test again. The assertion fails and leaves
the file as you changed it. Run the tool again to restore the input.

Use `--test` for interpreted tests, including pure Tower providers. Choose
`--test-native` for a provider that needs operating system calls. Only run
native tests and link objects you trust. To supply your own runtime, use
[`--test --test-native-runtime OBJECT`](../scaffolding/tests/README.md).

### Keep the native SDK outside the project

With [`--project-root`](modules.md#project-root), the file named by
`--providers` must be inside the project. A path or symlink to a catalog
outside it fails with `Source is outside --project-root`. A local catalog
can import the installed one through the compiler's library lookup.

Put `hosted.tower` and a file named `choices.tower` in a `project/` folder
beside the unpacked `tower/` folder. For Linux x64, Windows x64 and macOS
Arm64, put this line in `choices.tower`.

```tower
import host.tool_targets;
```

For Linux Arm64 and Intel macOS, use `import host.tool_targets_next;`.
From inside `project/`, run the program first to write `numbers.bin`, then
test it. On Windows use `../tower/tower.exe`.

```sh
../tower/tower --run hosted.tower --project-root . --providers choices.tower
../tower/tower --test-native hosted.tower --project-root . --providers choices.tower -o passed.txt --depfile passed.d
```

The first rule in `passed.d` names both catalogs, the selected provider,
the test runtime and the allocator. Add `--depfile-missing` to track where
a new local catalog could take precedence. A second rule then names the
missing file, for example `host/tool_targets.tower`. Omit this option
with Make or Ninja. They can stop on a missing prerequisite or rebuild
on every invocation.

## Files

- `file_system`: read, write, list, copy and replace a file in one step. Errors are one
  `FileError` list for every platform. Windows lets nobody replace a file that another
  program has open, such as a virus scanner. There `file_write_atomic` tries again for
  about two seconds. `file_link` gives a file a second name without a copy, and
  `file_lock` lets one program at a time do something, also when the program that holds
  the lock is killed. `disk_space` tells how many bytes are free.
- `file_tree`: paths and sorted recursive listings.
- `file_requests`: the same work without waiting. A page has only this one, for the
  files it is served and for the browser's storage.

## Window and input

- `window`: one window with its size, scale, fullscreen, cursor, clipboard and title. A
  backend updates `WindowStatus` before each frame.
- `input_feed`: a backend translates events and passes them on. The feed makes one
  `DeviceState` per frame, in which a short press between two frames is still seen.
  A test or a script can feed events the same way.
- `input_events`: compares two states and lists what was pressed, held, released, typed
  and moved.
- `input_state`: the state itself. Keys are physical positions with USB HID numbers, and
  text arrives separately. Pads hold raw axes. `stick_past_axes`, `stick_past_circle`
  and `pad_past_zones` remove a dead zone that the program chooses.

`platform_input` is for a surface of the program's own with a fixed set of controls:
six direction keys, one stick and one pointer. `graphics/native_window` is for programs
that link SDL and choose display modes.

## Sound

- `audio_output`: stereo f32 samples that a device pulls. The output goes on in real
  time without a device and moves to the next one when a device goes away.
- `audio_mixer`: 256 voices from clips or streams, with volume per side, pitch, loops
  and fades. The program and the device share a ring of commands, so neither waits.
- `sound_bank` numbers sounds whose samples can be replaced while they play.
  `stream_feeder` decodes long sounds ahead of the mixer.

## Drawing

`graphics/gpu_device` is a device whose buffers, textures and pipelines last as long as
the program wants. It records with the same `gpu_draw`, `gpu_dispatch` and passes as
[`graphics/gpu`](../scaffolding/library/graphics/README.md), which describes one frame at
a time. Textures, passes, samplers and pipelines take option structs in which zero is the
usual choice. Depth, mips, samples and several color targets are in the interface but in
no backend yet. Asking for one returns null, names it in `gpu_device_detail` and leaves
the device usable. `graphics/upload_ring` hands out upload memory for frames in flight.
`graphics/sprite_painter` draws many flat pictures at once with it, see
[Sprites](../scaffolding/library/graphics/README.md#sprites).

`graphics/gpu_screen` puts such a device into a window, with a picture that follows its
size. It waits for a browser that has not answered, tells the user once why nothing can be
drawn, and opens another device after one was lost. The program makes what it draws with in
`make`, which runs for each device.

## Backends

| Contract | Windows | Linux, macOS | Page |
| --- | --- | --- | --- |
| Program, clock, threads, files, requests | yes | yes | yes, without threads |
| Child processes | yes | yes | no |
| Window and input | Win32, XInput | headless | canvas |
| Sound | WASAPI | headless | Web Audio |
| `graphics/gpu_device` | Vulkan 1.1 | Vulkan 1.1, without a window | WebGPU |

A headless window has a size and takes fed input but shows nothing. Headless sound
keeps the samples for a check. A program for Linux or macOS therefore runs without a
display and plays nothing. macOS has no Vulkan itself. A program there looks for the
loader of the Vulkan SDK and draws with a driver such as SwiftShader, but not yet on the
Mac's own graphics card. `host/target_portable.tower` is for targets that have no backend:
every call answers that it is unavailable. To try it on Linux,
compile a program with `--providers scaffolding/tests/targets_portable.tower`.

## Checks

`scaffolding/check/area_devices.tower` has them as steps. They have passed on Windows and Linux for x64 and on Linux for
Arm. No Mac has run them yet.

| Check | Where it runs |
| --- | --- |
| The unit tests of these modules in one suite, `tests/library_suites/platform_suite` | every system |
| `tests/platform/programs`: program start, files, processes, requests, window, sound, alert and graphics, with a window, sound and alert that the checks control | every system |
| `tests/platform/desktop_programs`: the window, sound, message box and clipboard of Windows | Windows |
| `tests/platform/windows_programs`: the same with the programs that need a person | compiled on every system |
| `tests/platform/programs` for Linux and for macOS | compiled on every system |

A check of graphics runs on SwiftShader, which draws on the processor and comes with the
browser of the tests. `tests/platform/graphics_cards` then runs it on every graphics card of
the computer. It prints `uses: NAME` for each, and a computer without a graphics card says so.
A check fails without any device, and never ends as skipped.

No check shows a window, takes focus, moves the pointer, plays sound or opens the user's
clipboard. The check of the window messages first moves into a window station of its own and
stops if Windows refuses that. Windows denies every program the clipboard while the computer
is locked, so the same check also runs on a scripted one, `tests/platform/clipboard_windows`.
The program `tools/window_report.tower` opens a visible window and prints what it receives, for
trying a keyboard or a pad by hand.

What a check expects may not depend on the speed of the computer. A limit that can catch a
wrong backend, such as a sleep that ends on time, is measured until one round shows it. A
wait for something that has to come ends after five minutes, see `library/test_waiting`.

## Limits

- The full window, sound and graphics backends still need a checkout. The
  native archives include only the host modules for tools without a window.
- One window per program.
- Dead keys and input methods work through the text that the system sends. There is no
  interface for showing an unfinished composition.
