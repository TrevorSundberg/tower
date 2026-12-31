# JavaScript bridge

`library/js.tower` lets Tower code compiled to wasm32 use JavaScript values and
APIs: in browser pages and workers, in Node (including `worker_threads`), and
under a strict Content-Security-Policy. The JavaScript side is one small ES
module, [`library/js/bridge.mjs`](../scaffolding/library/js/bridge.mjs), with
no API-specific code. It keeps a table of JavaScript values addressed by `u32`
handles and implements generic operations as `env.jsb_*` imports. Everything
that knows an API lives in Tower. The module needs no `eval`, no
`SharedArrayBuffer`, no cross-origin isolation and no wasm feature beyond the
module's own.

```tower
import tower;
import library.js;

fn doubled(context: usize, value: JsValue): JsValue {
    return js_number(value.number() * 2.0);
}

export fn describe(input: u32): u32 {
    var settings = js_value(input);
    var result = js_object();
    result.set_number("area", settings.get_number("width") * settings.get_number("height"));
    result.set("double", js_function(doubled, 0));
    if settings.get_number("width") < 0.0 {
        return js_throw_error(JsErrorKind.RangeError, "width must not be negative").handle;
    }
    return result.handle;
}
```

```js
import {instantiate} from './library/js/bridge.mjs';
const bridge = await instantiate(await (await fetch('describe.wasm')).arrayBuffer());
const {area, double} = bridge.call('describe', {width: 4, height: 5});   // 20, double(21) === 42
bridge.call('describe', {width: -1, height: 5});                         // throws RangeError
```

## Handles

A `JsValue` holds a handle. Handle 0 marks a failed operation; 1 to 5 are
`undefined`, `null`, `true`, `false` and `globalThis`. A handle with the high
bit set carries an integer in [-2^30, 2^30), so small numbers cross the
boundary without a table slot, and Tower encodes and decodes them without a
call. Bit 30 marks a permanent value: `js_literal("text")` interns the string
literal at that address once, and `value.permanent()` copies a value cached for
the life of the instance, such as a global object. Permanent values are never
released and are not counted as live slots. All other handles are slots.

Tower runs JavaScript-facing code inside an entry: an export called through
the bridge's `call`, a callback made by `js_function`, or a `then()` callback.
Each entry has a handle scope. Slots created during the entry are released
when it returns, unless `keep()` was called on them; a kept slot lives until
`release()`. `js_scope_open()` and `close()` add nested scopes for loops that
create many temporaries. Arguments are borrowed: the bridge releases them
after the entry, unless `keep()` took one over to store it. Each slot carries a generation that advances when the slot
is reused and when `keep()` is called, and a scope releases only the slots
whose generation still matches the one it recorded. Releasing the newest slot
of the innermost scope also drops its record, so long entries that release
what they create keep the record short.

Exports called without `call` (for example `instance.exports.f()`) have no
scope. Use `call`, or release slots explicitly.

## Failure

A JavaScript exception during an operation returns a failed value and leaves
the exception pending. Every operation given a failed receiver or argument
fails again without running and without replacing the pending exception, so a
chain of calls can be checked once. `js_exception()` takes the exception (a
failed value if there is none) and `js_pending()` tests for one. An entry that
returns `js_throw(value)` or another failed value throws the pending exception
to its JavaScript caller: `js_throw_error(JsErrorKind.TypeError, "message")`
reaches the caller as a `TypeError`. Callbacks nest: an exception thrown by a
Tower callback crosses the JavaScript caller and returns to the Tower code
below it as a failed value with the same exception pending. A Tower trap
becomes a `WebAssembly.RuntimeError` with the trap message when the module
imports `tower.trap`. A trap unwinds Tower frames without running their
`defer` cleanup, so the bridge closes the scopes the entry opened; an entry
that returns normally with a nested scope still open is reported as an error.
`js_rethrow()` and `value.must()` throw the pending exception into
JavaScript at once. They unwind Tower frames the same way, so they suit code
that owns no Tower resources, such as tests; returning a failed value remains
the ordinary way to throw.

## Operations

Values: `js_undefined`, `js_null`, `js_bool`, `js_global_this`, `js_int`,
`js_usize`, `js_number`, `js_literal`, `js_string` (UTF-8 data and length),
`js_text`, `js_buffer_string`, `js_object`, `js_array`, `js_global("Name")`,
`js_new0("Name")` to `js_new3` and `js_new` (`new globalThis.Name(...)`),
`js_error`, `js_error_text` (with a cause), `js_module()` and `js_memory()`.

`JsValue` methods: properties named by string literals (`get`, `set`, `put`
which also releases the stored value, `has`, `remove`, `get_number`,
`get_i32`, `get_u32`, `get_bool`, `set_number`, `set_bool`, `set_literal`) or by
values (`get_key`, `set_key`); elements (`at`, `set_at`, `length`, `push`,
`append`, `keys`); calls (`call0` to `call4`, `call` with an argument array,
`call_number0` to `call_number4` and `call_number` returning `Number(result)`
without a slot,
`invoke0`, `invoke1`, `invoke`, `invoke_with` and `construct`); types
(`type`, `is_undefined`, `is_null`, `is_nullish`, `is_string`, `is_number`,
`is_function`, `is_object`, `instanceof("Name")`, `instanceof_value`,
`brand` and `brand_is("VideoFrame")` (the `Object.prototype.toString` tag,
which also recognizes values of other realms), `truthy`, `same`,
`equals("literal")`); conversions (`number`, `i32`, `u32`,
`utf8` into a `ByteBuffer`, `to_string`); bytes (`byte_length`, `read_bytes`,
`bytes_into`); promises (`then`); and lifetime (`failed`, `ok`, `keep`,
`release`, `dup`, `permanent`, `owned`, `small`).

`utf8` runs an object's `toString` once. It reads a string with one crossing
when the text fits the buffer's spare capacity and with two otherwise; an
object takes more, because its result first becomes a string. Text passed to
JavaScript keeps a leading U+FEFF.

Names passed as `u8*` must be string literals. The bridge caches their text
by address, so heap or stack bytes would return stale names; use `get_key`
for computed names. Calls with up to four arguments (`call0` to `call4`,
`invoke0` to `invoke2`, `js_new0` to `js_new3`, `call_number0` to
`call_number4`) pass their handles as parameters and call the JavaScript
function directly; longer argument lists are arrays of `JsValue` in linear
memory. A call of a missing method fails with a `TypeError` that names it.

## Linear memory

`js_bytes`, `js_array_buffer` and `js_typed_copy` copy memory into new
JavaScript objects. `js_bytes_view` and `js_view` create live views. Growing
memory detaches every view of the old buffer; the bridge notices the detached
buffer and re-creates each view it holds before the next operation that reads
one. An object already handed to a JavaScript API keeps the detached buffer,
so do not grow memory while one is in use, for example during an asynchronous
copy into it. `js_bytes_view_of(memory, address, length)` and `js_view_of`
view another instance's `WebAssembly.Memory`; the bridge re-creates such a
view when it finds that memory's buffer detached. `read_bytes` and
`bytes_into` copy an `ArrayBuffer`,
`SharedArrayBuffer`, typed array or `DataView`, from any realm, into linear
memory with one `TypedArray.set`.

## Callbacks and promises

A callback is `fn f(context: usize, argument: JsValue): JsValue`, a
`function(JsValue, usize, JsValue)` value. `js_function(f, context)` makes a
JavaScript function that runs `f(context, first argument)` as an entry;
`js_function_arguments` passes an array of all arguments, and
`js_function3` makes a JavaScript function whose first three arguments
become the parameters of a `function(JsValue, usize, JsValue, JsValue,
JsValue)` (undefined when missing), without an arguments array. The bridge calls it
through the exports `jsb_callback` and `jsb_callback3` in `library/js.tower`.
The context word is the caller's, typically the address of a state struct.

`js_bound_method(name, length, callback, context, owner)` creates a named
JavaScript method. Even when extracted from its object or called through
a proxy, it calls `callback(context, owner, first, second)`. Missing
arguments are undefined. The displayed length can be 0, 1 or 2. The
method still forwards both arguments when supplied.

`target.define_forwarded(name, owner, setter, context)` installs an
enumerable, configurable property. Its getter reads `owner[name]` on
each access. A write calls `setter(context, owner, value, undefined)`.
The setter decides whether to update the owner. Pass a null setter for a
read-only property. Both helpers take a static name. Their JavaScript
closures retain the owner directly, so the original handle can be released.
Keep any Tower state addressed by the context alive while callers can
still invoke the functions.

`js_promise(&resolve, &reject)` makes a promise and its resolving functions.
`value.then(fulfilled, rejected, context)` attaches callbacks (either may be
`null`); the callback's result settles the derived promise and a failed result
rejects it with the pending exception.

## JavaScript side

`instantiate(source, {imports, print, start})` compiles bytes (or takes a
`WebAssembly.Module`), instantiates it with the bridge imports merged with
`imports`, and runs `tower_main` in a scope unless `start` is false.
`createBridge({print})` returns the same object for manual instantiation:
`imports(extra)`, `attach(instance, module)` and `start()`. `call(name,
...values)` runs an export in a fresh entry: every JavaScript value becomes a
borrowed handle argument, the result handle's value is returned, and a failed
result throws the pending exception. `put`, `get`, `keep` and `release` handle
values directly; `exports`, `module`, `memory` and `live` describe the
instance. `tower.print` output goes to `print`, one line per call.
`createBridge` and `instantiate` accept `extensions`: functions that receive
the bridge's internals (the import table, the current scope context, slot
and exception helpers, and callbacks run by `attach`) and add imports. The
core needs none; `library/js/fibers.mjs` and `library/js/await.mjs` are such
extensions.

[`library/js/worker.mjs`](../scaffolding/library/js/worker.mjs) starts a
browser worker or a Node `worker_threads` worker: the first message carries a
`WebAssembly.Module` as `module` and an export name as `entry`. The worker
instantiates the module and calls `entry` with that message and each later
one, in order, queuing messages that arrive while it starts.

The module has a single `export` statement at its end and no top-level
`await`, `import.meta` or imports, so bundlers can inline it into a classic
worker script or a CommonJS file. Node from 22.12 can `require()` it; Node
20.16 CommonJS code loads it with `import()`.

## Typed bindings

Modules in `library/js/` wrap the JavaScript APIs one to one on top of the
generic operations. Each interface is a struct holding its `JsValue` with an
`[implicit]` conversion back to `JsValue`, so typed values pass to generic
calls unchanged; methods are named after the JavaScript members in snake
case, and stored values offer `keep` and `release`.

| Module | Contents |
| --- | --- |
| `library.js.messaging` | `JsWorker`, `JsMessageChannel`, `JsMessagePort`, the worker global scope, `JsNodeWorker` and `js_node_parent_port` (`node:worker_threads`), `JsBlob` and object URLs |
| `library.js.wasm` | `WebAssembly.compile`, `instantiate`, `validate`, `JsWasmModule` |
| `library.js.fetch` | `fetch`, `JsResponse`, compression streams, `atob`, `btoa`, `URL` |
| `library.js.timers` | `js_now` (`performance.now`), timeouts, intervals, `queueMicrotask`, the navigator |
| `library.js.node` | `process`, `node:fs` and `node:fs/promises`, `node:child_process`, `node:path`, `node:url`, `node:os` |
| `library.js.webcodecs` | `JsVideoEncoder`, `JsVideoFrame`, `JsEncodedVideoChunk`, `JsAudioData`, `JsEncodedAudioChunk` |
| `library.js.canvas` | `JsCanvas` (`OffscreenCanvas` or a canvas element), `JsCanvas2d`, `JsImageBitmap`, `JsImageData` |
| `library.js.webgl2` | `JsWebGl2` and `enum Gl: i32` with the WebGL 2 constants a capture path uses (`Gl.Texture2D`, ...); a method returns `bool` where JavaScript returns nothing |
| `library.js.webgpu` | `JsGpuAdapter`, `JsGpuDevice`, `JsGpuQueue`, `JsGpuBuffer`, `JsGpuTexture`, `JsGpuCommandEncoder`, `JsGpuComputePass`, `JsGpuComputePipeline`, descriptor helpers and the usage, map mode and shader stage flags |

WebGL enum values are fixed by the specification, so they are an enum
rather than property reads (the constants of an extension come from the
extension object); the checks compare every one with the
live context. WebGL objects stay plain `JsValue`s, null where WebGL allows.

Node built-ins are reached at run time through `process.getBuiltinModule`, so
a module that uses them still loads in a browser, where they are undefined.

## Async functions

`library/js_await.tower` adds `async fn` and `await` on every engine that the
core supports. The compiler turns such a function into a state machine, so it
needs no fibers, JavaScript Promise Integration or asyncify.

    import library.js;
    import library.js_await;

    async fn text_of(address: JsValue): JsValue {
        var response = await js_global("fetch").invoke1(address);
        if response.failed() { return response; }
        return await response.call0("text");
    }

Instantiate the module with the extension of
[`library/js/await.mjs`](../scaffolding/library/js/await.mjs):

    import {instantiate} from './bridge.mjs';
    import {awaits} from './await.mjs';
    const bridge = await instantiate(bytes, {extensions: [awaits]});

A call runs at once up to its first `await` and returns a promise. `await`
gives the fulfilled value, or a failed value with the reason pending. A failed
result rejects the promise. `defer` runs when the function ends, not while it
waits. `await` works only in the async function's own body. The two words are
reserved only in modules that import `library.js_await`.

Locals that are used across a wait live in a heap frame, which is freed when
the function ends. Without memory for it, the promise rejects with a
`RangeError` and nothing of the function runs. A promise that never settles
keeps the frame and its handles, and nothing stops a waiting function from
outside. A trap rejects the promise and loses the frame, without `defer`.

Handles made in a call live until it ends, so a loop that waits many times
should open a scope with `js_scope_open()` for what each round makes and close
it at the end of the round. A call takes its own handles for
`JsValue` parameters that it uses after a wait, also for those in structs.
What a pointer parameter leads to is the caller's to keep alive.

Limits:

- An async function returns a `JsValue`: for the caller it is the promise.
- A struct parameter with an array of `JsValue`s cannot be used after a wait.
  Copy the elements into locals with `dup()` before it.
- Nothing with an alignment above 8 bytes can live across a wait.
- The C emitter (`--emit c`) refuses these programs, as it has no function
  values, and Stronghold refuses every async function.
- The number of microtask turns can differ from that of a hand-written chain of
  callbacks, so do not rely on the order of two independent promises.

Use fibers instead where code must wait inside ordinary functions that it
calls. One module can use both: pass `{extensions: [awaits]}` to the
`instantiate` of `fibers.mjs`. `js_await` belongs to fibers and fails in an
async function.

## Optional fibers

`library/js_async.tower` lets Tower code wait for promises as an async
function does. `js_async(callback, context)` runs `callback(context,
undefined)` as a fiber at once and returns a promise for its result; inside
it, `js_await(value)` suspends the fiber until the value settles and returns
the fulfilled value, or a failed value with the reason pending.
`js_async_function` makes a JavaScript function that starts a fiber on each
call and returns its promise. Fibers need a module instantiated by
`instantiate` from
[`library/js/fibers.mjs`](../scaffolding/library/js/fibers.mjs), an extension of
the core bridge, and a way to suspend WebAssembly: JavaScript Promise
Integration (`WebAssembly.Suspending` and `WebAssembly.promising`), or, on
any engine, a module that Binaryen's asyncify pass transformed (`wasm-opt
--asyncify --pass-arg=asyncify-imports@env.jsb_await`), which `instantiate`
recognizes by its `asyncify_start_unwind` export. Without either, `js_async`
fails with a `TypeError`.

Each fiber has its own scope context and pending exception, and its own
shadow stack in linear memory, because fibers interleave. `fibers.mjs`
switches the module's stack pointer, which it exports by rewriting the
export section of the module's bytes before compiling them
(`exportStackPointer`); a module compiled elsewhere lets only one fiber wait
at a time. A resumed fiber calls `jsb_resume` before anything else, which
makes its stack and context current again within the same task. `js_await`
works only in the fiber's own code: a callback that JavaScript calls inside a
fiber gets a failed value, because JavaScript frames cannot be suspended.
With asyncify, a waiting fiber's frames unwind into 64 KiB of asyncify data
of its own, and their shadow stack stays as with JSPI; the reaction to the
awaited value makes the fiber's context and stack pointer current and
rewinds the frames up to the wait.

## Engines

The core (`library/js.tower`, `bridge.mjs`, `worker.mjs`) and the typed
bindings need no JavaScript Promise Integration, `SharedArrayBuffer` or
cross-origin isolation, and run on Chrome 91, Firefox 113, Safari 16.4 and
Node 20.16 or 22.3 and later. Before Chrome 93 the `cause` of `js_error_text`
is ignored, as `new Error(message, {cause})` is there. Firefox before 114
cannot start `worker.mjs` as a module worker; bundle it into a classic worker
script for those versions. Features that need newer engines stay in separate,
optional modules that a program imports explicitly, such as the fibers, which
need JavaScript Promise Integration unless the module was built with asyncify.

## Measurements

Two calls do in one crossing what took two: `value.uint8_length()` is the
length of a Uint8Array (`instanceof Uint8Array`, so a Node Buffer too) or -1
for any other value, and `value.call2_kept(name, a, b)` is `call2` whose
result comes back kept, for results that are stored beyond the entry (release
them when done).

`scaffolding/tests/js_bridge/bench.mjs` times each operation of
`bridge_bench.tower` inside one entry, 1,000,000 times, best of seven. On an
AMD Ryzen AI Max+ 395 under Windows 11 with Node 26.15.1 and other work
running, in nanoseconds per operation: `get_number` 8, `set_number` 8,
`get(...).i32()` of a small integer 9, `js_literal` 5, `equals` 10, `call0` 15,
`call_number0` 14, `call2` 32, `get` of an object plus `release` 48, an
8-byte `js_string` plus release 71, `utf8` of 16 characters 21, a 64-byte
`js_bytes` plus release 66, a 64-byte `read_bytes` 41, a Tower to JavaScript
to Tower callback 43, an entry through `call` 49, and `js_scope_open` plus
`close` 22. A slot costs about 40 ns more than a handle-free operation.
Calling the fixed-arity forms directly instead of through an argument array
made `call0` 41 percent and `call_number0` 29 percent faster in interleaved
runs on a loaded machine.

## Tests

[`scaffolding/tests/js_bridge/bridge_checks.tower`](../scaffolding/tests/js_bridge/bridge_checks.tower)
exercises every operation: constants, small and large integers, negative zero
and NaN, UTF-8 round trips beyond the ASCII fast path and with a leading
U+FEFF, a `toString` that answers differently each time or appends to the
buffer being filled, a `byteLength` beyond memory, `process` and `navigator`
defined as null, objects, arrays, globals, constructors, exceptions from JavaScript and from Tower callbacks,
propagation of failed values, callbacks nesting through JavaScript, kept
arguments, copies and views of linear memory across memory growth, nested
scopes, promise chains with rejection, and a worker that instantiates the
posted module and reads a transferred buffer. It imports
`binding_checks.tower`, which covers the typed bindings: the clock, globals,
WebAssembly compilation and `CompileError`, `atob`, `URL`, `Response`,
`Blob` and object URLs, a gzip round trip through compression streams, a
`MessageChannel` message, a cleared and a fired timeout, and in Node the
`process` object, files in a temporary directory through `node:fs` and
`node:fs/promises`, file URLs and a child process. The worker check uses the
typed worker wrappers. `media_checks.tower` draws on 2D canvases
(`getImageData`, `drawImage` with and without scaling, `putImageData`,
`transferToImageBitmap`), renders a GLSL ES 3.00 triangle into a WebGL2
framebuffer texture and reads it with `readPixels`, through a pixel pack
buffer with a fence and `getBufferSubData`, uploads pixels and a canvas with
`texSubImage2D`, checks the WebGL constants, and exercises `VideoFrame`
(from bytes, `copyTo`, `clone`, `close`), `AudioData` and a VP8
`VideoEncoder`. A host without `OffscreenCanvas` uses a canvas element
where a document exists. `webgpu_checks.tower` doubles a storage buffer
with a WGSL compute shader through an automatic and an explicit pipeline
layout, reads it back with `mapAsync`, writes and views a texture, imports a
`VideoFrame` as an external texture into a bind group, catches a validation
error in an error scope and destroys the device. A platform that refuses the
import with an `OperationError`, such as Chromium on SwiftShader, names that
check as skipped. Playwright's
Chromium runs with the flags of `scaffolding/tests/webgpu`, which provide
SwiftShader's Vulkan where no GPU exists; a host without an adapter names
the WebGPU checks as skipped. The checks end with no live slots.
`fiber_checks.tower` runs six fibers with deep recursion and random timer
waits, twenty that resume in the same microtask checkpoint, frames made after
a resume that live across the next wait, nested fibers, `Promise.all` of
fibers, rejections, refused waits in callbacks, traps before and after
waiting, async functions, `must` and `js_rethrow`, and timer entries that
run while fibers wait, again ending with no live slots. `fiber_run.mjs` runs
it in Node with JavaScript Promise Integration where Node has it, and its
asyncify variant `fiber_checks.asyncify.wasm` wherever that exists (the
Makefile makes it when `WASM_OPT` names Binaryen's wasm-opt, by default the
one on the `PATH`); with neither, it reports the checks as skipped by name.
The browser page runs it after the core checks. `run.mjs` (ES module) and `run.cjs` (CommonJS) run it in Node;
`browsers.mjs` serves `scaffolding/` with
`script-src 'self' 'wasm-unsafe-eval'` and runs `page.html` headless through
Playwright, checking that `eval` is refused and that no other violation
occurs. It runs each browser twice: in an ordinary page, which names the
SharedArrayBuffer checks as skipped in its result, and in a cross-origin
isolated page, where they run. The Makefile runs both Node hosts, the fiber
host and Chromium:

```sh
mkdir -p build/js-bridge
make -C build/js-bridge -f "$PWD/scaffolding/tests/js_bridge/Makefile" TOWERC="$PWD/build/native/tower" check
```

`BROWSERS="chromium firefox webkit"` selects more Playwright browsers
(`chrome` and `msedge` select installed channels), and `TOWER_PLAYWRIGHT` the
path of a `playwright` or `playwright-core` module other than the
playground's.
