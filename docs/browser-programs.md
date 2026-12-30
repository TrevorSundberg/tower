# Tower programs in a browser

## A standalone page or script with library.js

A program using `library.js` can compile directly to a single browser file.
The compiler links the same Wasm as `--target wasm32-unknown-unknown` and
embeds it with the JavaScript bridge and async/await support. There is no
separate Wasm fetch. For example, save this as `hello.tower`.

```tower
import tower;
import library.js;

export fn begin(host: u32): u32 {
    var title = js_value(host).get("title");
    js_global("document").set("title", title);
    return title.handle;
}
```

Save your own page as `shell.html`. Place exactly one `{{{ SCRIPT }}}`
marker after the elements the program will use. The compiler replaces
that marker with a complete script element.

```html
<!doctype html>
<meta charset="utf-8">
<title>Loading</title>
<p id="status"></p>
{{{ SCRIPT }}}
```

```sh
echo 'host.title = "Ready"' > before.js
echo 'document.getElementById("status").textContent = result' > after.js
tower hello.tower --target browser --entry begin -o hello.html \
  --shell-file shell.html --pre-js before.js --post-js after.js
```

The optional JavaScript fragments run once per startup in the same
function scope. Supply each option at most once. Use UTF-8 for all inputs.
The installed `tower` command uses its bundled SDK and runs offline.
If you omit `-o` it writes the source basename with the `.html`, `.js` or
`.mjs` suffix in the current directory. The development compiler
`towerc` accepts the same options with an explicit output. Add
`--depfile hello.d` to the `towerc` command to record the shell, hooks and
SDK scripts as build inputs. Both commands insert the fragments verbatim.

1. `--pre-js` runs before instantiation. Set properties on `host`, supply
   extra Wasm imports via `options.imports`, or set `options.print` for
   output. The default host includes a URL. HTML and ESM also supply
   `host.import` for dynamic imports.
2. The bridge calls `tower_main` to initialize the program. With `--entry`,
   it then calls that exported function. It accepts zero parameters or one
   borrowed `u32` handle to the host and returns void or a `u32` handle to
   a JavaScript value. Omit `--entry` to get the bridge itself.
3. `--post-js` can use `host`, `bridge` and `result` after a successful call.
   In HTML and ESM it sees the resolved value and can use `await`. In a
   classic script an async entry returns a promise to the hook.

| Output | How to use it |
| --- | --- |
| `--emit html` (default) | Open the file directly or serve it. Await `globalThis.program` for the result. Omit `--shell-file` to use the built-in page. |
| `--emit js` | Use a classic script tag. Startup is synchronous, subject to the browser's synchronous compilation limit. The hook can put the result on an application object. |
| `--emit esm` | Import `load` and call `await load()` or `await load(myHost)`. Each call creates a separate instance. |

Use an external script or ES module for a policy that forbids inline code.
Wasm compilation must be allowed. Inline scripts reject `</script` in any
letter case and `<!--`, even in strings or comments. Both fragments are
function bodies. Use dynamic import to load another module or put static
imports in a separate module that calls `load`.

This target accepts one executable source with normal Tower imports and the
built-in Wasm linker. To package a separately linked image, use
[library.browser_output](../scaffolding/library/browser_output.tower).
It exposes the same writer, a shell with optional before and after buffers,
and a page writer for ordered external scripts. The application supplies
`library/js/bridge.mjs` and `library/js/await.mjs` from the same kit.

### Programs served as separate files

[library.js_launchers](../scaffolding/library/js_launchers.tower) writes
small launchers for a page, a classic worker or Node. A page can select a
Wasm file at runtime. The worker queues messages and transferred ports
while the page module installs its handlers. The Node launcher can select
an Asyncify image when the engine lacks JSPI. Use `library/js/fibers.mjs`
for a program built with `library.js_async`.

Two optional SDK modules handle library startup before Tower can run.

- [worker.mjs](../scaffolding/library/js/worker.mjs) starts a worker from a
  message with `module` and `entry`. Before the first message,
  `configureWorker` can select a memory or connector section, pass the
  module exports to the entry, and run a synchronous setup callback.
- [packed.mjs](../scaffolding/library/js/packed.mjs) provides
  `packedLibrary` for a compressed library with its own decoder. It
  accepts a program and an optional second image or URL, shares one
  startup promise and allows a retry after failure. The decoder export
  contract and the custom memory section are described in the module.

## Programs using library.program and WebIDL

A program that imports `library.program` and the generic modules beside it (window, input,
sound, files, GPU) also builds as a web page, from the same source:

```sh
towerc PROGRAM.tower --target wasm32-unknown-unknown --webidl \
  --foundation scaffolding/foundation.tower --providers scaffolding/host/targets.tower -o NAME.wasm
towerc scaffolding/tools/program_page.tower --interpret \
  --foundation scaffolding/foundation.tower > NAME.html
```

Any web server on `localhost` or HTTPS can serve the two files from one folder. The page is
the same for every program: it loads `NAME.wasm` beside it. The parts of its address after
`?`, separated by `&`, are the program's arguments.

[program_page.tower](../scaffolding/library/program_page.tower) prints a page with a title, an
icon and a line that stands there while the program loads, from three lines of Tower.

`--wasm-memory-bytes N` sets the most memory the program can grow to. The default is
268435456. Memory is taken when the program needs it, so a higher limit costs nothing.

## The JavaScript

[page_bindings.tower](../scaffolding/host/page_bindings.tower) prints the page's JavaScript.
WebIDL imports are plain Wasm imports that the page must supply, so it calls the browser's
APIs, moves bytes, and leaves every decision to the Tower modules in `scaffolding/host`.
Other browser APIs need no new JavaScript:
[browser_objects.tower](../scaffolding/library/browser_objects.tower) holds objects of the
page by number, reads their properties and calls their methods. The WebGPU backend is
written that way.

`globalThis.program` is a promise of the exit status, or of the error that stopped the
program. The page shows that error to the user too, for example a trap for missing memory.

## What differs from a desktop

Program:

- There is one thread. `thread_open` returns null.
- Leaving the page in any way stops the program, as closing a window does. If the browser
  shows the same page again, with the back button for example, the program starts anew.
- A program that declares a C function outside `library/libc.tower` compiles but does not
  load. The error names the missing import.

Files:

- `executable_directory` is the page's folder. Content is downloaded from there. Storage is
  a database of the browser.
- Browsers drop database transactions that a closing page has begun. The page leaves such
  changes in `localStorage` and stores them at its next start. This holds up to about 5 MB,
  and does not help when the browser itself is killed.

Window and input:

- The canvas fills the page. `window_set_size`, `minimum_size` and `window_set_minimized` do
  nothing, and `close_requested` stays false.
- A page may capture the pointer or go fullscreen only during a press. A refused request is
  tried again at the next key, button or finger press.
- When the browser ends a capture while the window has focus, the program sees one press of
  Escape, because the browser does not report that key.
- The browser keeps F5 and F12, and with Control or Command also R, L, T, W, N, I, J, V, Tab,
  0, plus and minus. All other keys go to the program only.
- Only pads that the browser maps to the W3C standard gamepad are reported.
- Input methods that compose characters and a touch device's keyboard are not supported.

Sound:

- The state is `Waiting` until the user's first key or button press, because a page may not
  play before it.
- A timer renders blocks of 512 frames that play 60 ms later. A frame of the program that
  takes longer than that is heard as a gap.
- Opening an `AudioContext` with a device can stop the page for 0.1 to 2 seconds. The page
  opens it without one and calls `setSinkId`, which works in the background.

GPU:

- The device is `Opening` for some frames, and creation returns null until then.
- In a browser without WebGPU, `graphics/gpu_screen` shows a sentence that says so in place
  of the picture.
- A refused shader is found while its pipelines are `Checking`.
- Reading back never waits. Return from the frame and ask again.

## Checks

[build_pages.tower](../scaffolding/tests/pages/build_pages.tower) builds the conformance
programs into `build/pages`. The release suite then opens them in
`playground/tests/browser/program-pages.spec.mjs`:

```sh
export TOWERC="$PWD/bootstrap/linux-x64/towerc"
mkdir -p build
"$TOWERC" scaffolding/tests/pages/build_pages.tower --foundation scaffolding/foundation.tower \
  --providers scaffolding/host/targets.tower -o build/build-pages
build/build-pages
npm run test:browser --prefix playground -- program-pages
```

Each program compares its own results and exits with 0. The spec opens it, reads the exit
status, and does what a program cannot do to itself: failed downloads, a storage limit,
leaving the page, and input. It holds no expected values of the library.

A script that drives a page in Chrome must replace `requestPointerLock` first if the program
captures the pointer. Chrome moves and confines the computer's own cursor even without a
visible window. The spec never captures it.
