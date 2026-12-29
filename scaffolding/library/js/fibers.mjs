// Optional fibers for Tower modules (library/js_async.tower): Tower code that
// waits for promises. A fiber's WebAssembly is suspended either with
// JavaScript Promise Integration (WebAssembly.Suspending and
// WebAssembly.promising), or, in a module that Binaryen's asyncify pass
// transformed (wasm-opt --asyncify --pass-arg=asyncify-imports@env.jsb_await),
// on any engine: there the fiber's frames unwind into a buffer of its own when
// it waits, and rewind from it when it resumes. instantiate uses asyncify for
// a module that exports asyncify_start_unwind. The core bridge (bridge.mjs)
// needs none of this. Programs that use js_async, such as tests, import
// `instantiate` from here instead of bridge.mjs. ES2019 syntax, like the core.
import {createBridge} from './bridge.mjs';

const FAILED = 0, UNDEFINED = 1;
const FIBER_STACK_BYTES = 1 << 18;
// The locals of a waiting fiber's frames, which asyncify saves after its own
// two pointers (where the next local goes, and the end).
const ASYNCIFY_BYTES = 1 << 16;
const UNWINDING = 1, REWINDING = 2;
const decoder = new TextDecoder(), encoder = new TextEncoder();

// A fiber runs its Tower callback through the export jsb_async_callback,
// called with WebAssembly.promising, on a shadow stack of its own (linear
// memory below __stack_pointer). The Suspending import jsb_await suspends it
// until a promise settles; the resumed Tower code calls jsb_resume at once,
// which makes the fiber's context and stack current again before any other
// Tower code of it runs (switching in the Suspending function's continuation
// would leave a microtask window in which another fiber runs with the wrong
// stack and context). Each fiber owns its handle scopes and pending exception,
// so fibers may wait and resume in any order. While a fiber runs, its context
// is current; when it waits or ends, the context and stack pointer of whatever
// started or resumed it are restored. A fiber resumes in a promise reaction,
// when no JavaScript or wasm runs below it, so what resumed it is the root
// context at the root stack pointer. Several fibers can wait at once only when
// the module exports __stack_pointer (see exportStackPointer); otherwise one
// fiber at a time shares the stack.
//
// With asyncify, the same happens without suspending the engine: jsb_await
// makes the fiber's wasm unwind (each frame saves its locals in the fiber's
// asyncify data and returns), so the export that ran the fiber returns, and
// the fiber's frames keep their shadow stack. The reaction to the awaited
// value makes the fiber's context and stack pointer current and calls
// jsb_async_callback again while rewinding: the frames come back from the
// data, up to the jsb_await call, which returns the fiber's id as with JSPI.
// `asyncify` (option) says that the module was transformed, which instantiate
// tells from its exports; without the option, jsb_await is Suspending wherever
// the engine has JSPI.
function fibers(internals, {asyncify: transformed = false} = {}) {
  const {root, createContext, env, attached, slot, put, get, fail, takeException, closeScope} = internals;
  const running = new Map();  // id -> fiber
  let nextFiber = 1, waiting = 0, rootStack = 0, stackPointer = null, promisingCallback = null, asyncify = null;
  attached.push(exports => {
    stackPointer = exports.__stack_pointer instanceof WebAssembly.Global ? exports.__stack_pointer : null;
    rootStack = stackPointer ? stackPointer.value : 0;
    asyncify = typeof exports.asyncify_start_unwind === 'function' ? exports : null;
  });

  function closeFiber(fiber) {
    running.delete(fiber.id);
    while (fiber.context.marks.length) closeScope(fiber.context.marks.length, fiber.context);
  }
  // Runs in a promise reaction once the fiber's wasm has returned, trapped or
  // thrown: nothing runs below, so the root context and stack are current.
  function settleFiber(fiber, threw, error) {
    internals.current = root;
    if (stackPointer) stackPointer.value = rootStack;
    if (!fiber.done) {
      fiber.done = true;
      closeFiber(fiber);
    }
    if (fiber.stack) {
      internals.exports.jsb_stack_release(fiber.stack);
      fiber.stack = 0;
    }
    if (fiber.data) {
      internals.exports.jsb_stack_release(fiber.data);
      fiber.data = 0;
    }
    if (!fiber.returned) throw threw ? error : new Error('A Tower fiber ended without its result');
    if (fiber.failed) throw fiber.error;
    return fiber.result;
  }
  // Starts callback(word, argument) as a fiber; the result is a promise for its result.
  function startFiber(callback, word, argument, putArgument) {
    const exports = internals.exports;
    if (!exports.jsb_async_callback || !asyncify && typeof WebAssembly.promising !== 'function')
      throw new TypeError('This JavaScript engine cannot suspend WebAssembly (no WebAssembly.promising), and the module has no asyncify');
    if (!stackPointer && waiting)
      throw new Error('Tower fibers can wait at the same time only when the module exports __stack_pointer');
    const fiber = {id: nextFiber++, context: createContext(), outer: internals.current, outerStack: 0, stack: 0, top: 0,
      suspended: false, done: false, returned: false, ok: false, value: undefined, result: undefined, failed: false, error: undefined,
      callback, word, argument: UNDEFINED, data: 0, ended: null};
    if (stackPointer) {
      fiber.stack = exports.jsb_stack_reserve(FIBER_STACK_BYTES) >>> 0;
      if (!fiber.stack) throw new RangeError('No memory for the stack of a Tower fiber');
      fiber.outerStack = stackPointer.value;
    }
    if (asyncify) {
      fiber.data = exports.jsb_stack_reserve(ASYNCIFY_BYTES) >>> 0;
      if (!fiber.data) {
        if (fiber.stack) exports.jsb_stack_release(fiber.stack);
        throw new RangeError('No memory for the asyncify data of a Tower fiber');
      }
    }
    fiber.context.fiber = fiber;
    fiber.context.marks.push(0);  // the fiber's own scope, closed when it ends
    running.set(fiber.id, fiber);
    const outer = internals.current;
    internals.current = fiber.context;
    if (stackPointer) stackPointer.value = fiber.stack + FIBER_STACK_BYTES;
    let promise;
    if (asyncify) {
      promise = new Promise((resolve, reject) => { fiber.ended = {resolve, reject}; });
      fiber.argument = putArgument ? put(argument) : argument;
      runAsyncify(fiber, false);
    } else {
      try {
        if (!promisingCallback) promisingCallback = WebAssembly.promising(exports.jsb_async_callback);
        promise = promisingCallback(callback, word, putArgument ? put(argument) : argument);
      } catch (error) {
        promise = Promise.reject(error);
      }
    }
    // It returned because the fiber waits, ended, or trapped.
    internals.current = outer;
    if (stackPointer) stackPointer.value = fiber.outerStack;
    if (!fiber.suspended && !fiber.done) {  // it trapped or threw
      fiber.done = true;
      closeFiber(fiber);
    }
    return promise.then(() => settleFiber(fiber, false), error => settleFiber(fiber, true, error));
  }
  // Runs a fiber's wasm (asyncify) until it waits, ends, traps or throws:
  // first from its start, then, `rewinding`, from the jsb_await call where it
  // waits, its frames restored from its data. An end settles fiber.ended, as
  // the end of WebAssembly.promising's call settles its promise.
  function runAsyncify(fiber, rewinding) {
    let threw = false, error;
    try {
      if (rewinding) asyncify.asyncify_start_rewind(fiber.data);
      internals.exports.jsb_async_callback(fiber.callback, fiber.word, fiber.argument);
    } catch (caught) {
      threw = true;
      error = caught;
    }
    const state = asyncify.asyncify_get_state();
    if (state === UNWINDING) asyncify.asyncify_stop_unwind();
    else if (state === REWINDING) asyncify.asyncify_stop_rewind();
    if (state === UNWINDING && !threw) {
      // It waits: its frames are in its data, and its stack keeps their memory.
      if (stackPointer) fiber.top = stackPointer.value;
      return;
    }
    if (fiber.suspended) {  // it trapped while unwinding: it will not resume
      fiber.suspended = false;
      --waiting;
    }
    if (threw) fiber.ended.reject(error);
    else fiber.ended.resolve();
  }
  // Whether the current code may wait: the fiber's id, or 0 with the reason
  // pending. JavaScript frames cannot be suspended (the engine refuses before
  // it calls the import), so a callback that JavaScript calls inside a fiber
  // cannot wait. A failed value fails again, with its exception still pending.
  function readyToWait(handle) {
    const context = internals.current, fiber = context.fiber;
    if (!fiber) {
      fail(new TypeError('js_await works only in a Tower fiber (js_async)'));
      return 0;
    }
    if (context.entries !== 0) {
      fail(new TypeError('A Tower fiber can wait only in its own code, not in a callback that JavaScript calls'));
      return 0;
    }
    if (handle === FAILED) return 0;
    if (!stackPointer && waiting) {
      fail(new Error('Tower fibers can wait at the same time only when the module exports __stack_pointer'));
      return 0;
    }
    return fiber.id;
  }
  // Suspends a fiber that readyToWait admitted until the value settles; its
  // promise gives the id back to the resumed fiber, which calls jsb_resume.
  function awaitValue(id, handle) {
    const fiber = running.get(id);
    fiber.ok = false;
    fiber.value = undefined;
    let value;
    try { value = get(handle); } catch (error) { value = Promise.reject(error); }
    fiber.suspended = true;
    ++waiting;
    internals.current = fiber.outer;
    if (stackPointer) {
      fiber.top = stackPointer.value;
      stackPointer.value = fiber.outerStack;
    }
    return Promise.resolve(value).then(result => {
      fiber.ok = true;
      fiber.value = result;
      return id;
    }, error => {
      fiber.value = error;
      return id;
    });
  }
  function resumeFiber(id) {
    const fiber = running.get(id);
    if (!fiber) return fail(new Error('Unknown Tower fiber ' + id));
    if (fiber.suspended) {
      fiber.suspended = false;
      --waiting;
      fiber.outer = root;
      internals.current = fiber.context;
      if (stackPointer) {
        fiber.outerStack = rootStack;
        stackPointer.value = fiber.top;
      }
    }
    const ok = fiber.ok, value = fiber.value;
    fiber.value = undefined;
    return ok ? put(value) : fail(value);
  }
  // jsb_await of an asyncify module. Called by a fiber that readyToWait
  // admitted, it makes the fiber unwind, and resumes it once the value settles;
  // called again while the fiber rewinds, it ends the rewinding and gives the
  // id to jsb_resume, which then only takes the value (the fiber's context and
  // stack are current already).
  function awaitAsyncify(id, handle) {
    if (asyncify.asyncify_get_state() === REWINDING) {
      asyncify.asyncify_stop_rewind();
      return id;
    }
    const fiber = running.get(id);
    fiber.ok = false;
    fiber.value = undefined;
    let value;
    try { value = get(handle); } catch (error) { value = Promise.reject(error); }
    fiber.suspended = true;
    ++waiting;
    Promise.resolve(value).then(result => resumeAsyncify(fiber, true, result), error => resumeAsyncify(fiber, false, error));
    const pointers = new Int32Array(internals.exports.memory.buffer, fiber.data, 2);
    pointers[0] = fiber.data + 8;
    pointers[1] = fiber.data + ASYNCIFY_BYTES;
    asyncify.asyncify_start_unwind(fiber.data);
    return 0;
  }
  // The reaction to the value that a fiber waits for (asyncify). Nothing runs
  // below a promise reaction, so the root context and stack pointer come back
  // when the fiber waits again or ends.
  function resumeAsyncify(fiber, ok, value) {
    if (!fiber.suspended || fiber.done) return;
    fiber.suspended = false;
    --waiting;
    fiber.ok = ok;
    fiber.value = value;
    fiber.outer = root;
    fiber.outerStack = rootStack;
    internals.current = fiber.context;
    if (stackPointer) stackPointer.value = fiber.top;
    runAsyncify(fiber, true);
    internals.current = root;
    if (stackPointer) stackPointer.value = rootStack;
    if (!fiber.suspended && !fiber.done) {  // it trapped or threw
      fiber.done = true;
      closeFiber(fiber);
    }
  }
  // The fiber's last call: its result while its slots live.
  function returnFiber(handle) {
    const fiber = internals.current.fiber;
    if (!fiber || fiber.done) throw new Error('jsb_async_return outside a Tower fiber');
    if (handle === FAILED) {
      fiber.failed = true;
      fiber.error = takeException();
    } else {
      try { fiber.result = get(handle); } catch (error) { fiber.failed = true; fiber.error = error; }
    }
    fiber.done = fiber.returned = true;
    closeFiber(fiber);
    internals.current = fiber.outer;
  }
  function asyncFunction(callback, word, all) {
    return (...args) => startFiber(callback, word, all ? args : args[0], true);
  }

  // jsb_function modes 2 and 3 run each call in a fiber and return its promise.
  const plainFunction = env.jsb_function;
  env.jsb_function = (callback, context, mode) => {
    if (mode < 2) return plainFunction(callback, context, mode);
    if (!callback) return fail(new TypeError('A Tower callback is null'));
    return slot(asyncFunction(callback, context, mode === 3));
  };
  env.jsb_async = (callback, context) => {
    try { return slot(startFiber(callback, context, UNDEFINED, false)); } catch (error) { return fail(error); }
  };
  env.jsb_await_ready = readyToWait;
  // Without JavaScript Promise Integration or asyncify no fiber exists, and
  // nothing waits.
  env.jsb_await = !transformed && typeof WebAssembly.Suspending === 'function' ? new WebAssembly.Suspending(awaitValue) :
    (id, handle) => asyncify ? awaitAsyncify(id, handle) : 0;
  env.jsb_resume = resumeFiber;
  env.jsb_async_return = returnFiber;
}

// The bytes of a module linked by wasm-ld with its shadow stack pointer (the
// first mutable i32 global) exported as "__stack_pointer", which fibers
// switch. Other modules come back unchanged.
function exportStackPointer(source) {
  const data = source instanceof ArrayBuffer ? new Uint8Array(source) :
    new Uint8Array(source.buffer, source.byteOffset, source.byteLength);
  if (data.length < 8 || data[0] !== 0 || data[1] !== 0x61 || data[2] !== 0x73 || data[3] !== 0x6d) return data;
  let at = 8;
  const unsigned = () => {
    let value = 0, shift = 0, byte;
    do { byte = data[at++]; value += (byte & 0x7f) * Math.pow(2, shift); shift += 7; } while (byte & 0x80);
    return value;
  };
  const skipLimits = () => { const flags = data[at++]; unsigned(); if (flags & 1) unsigned(); };
  const skipName = () => { const length = unsigned(); at += length; };
  // A constant expression: opcodes with their immediates up to `end`.
  const skipExpression = () => {
    for (;;) {
      const opcode = data[at++];
      if (opcode === 0x0b) return true;
      if (opcode === 0x41 || opcode === 0x42 || opcode === 0x23 || opcode === 0xd2) unsigned();
      else if (opcode === 0x43) at += 4;
      else if (opcode === 0x44) at += 8;
      else if (opcode === 0xd0) at += 1;
      else if (opcode !== 0x6a && opcode !== 0x6b && opcode !== 0x6c && opcode !== 0x7c && opcode !== 0x7d && opcode !== 0x7e) return null;
    }
  };
  let importedGlobals = 0, stack = -1, exportStart = -1, exportEnd = -1, exportBody = -1;
  while (at < data.length) {
    const sectionStart = at, id = data[at++], size = unsigned(), body = at, end = at + size;
    if (id === 2) {
      for (let count = unsigned(); count > 0; --count) {
        skipName();
        skipName();
        const kind = data[at++];
        if (kind === 0) unsigned();
        else if (kind === 1) { at += 1; skipLimits(); }
        else if (kind === 2) skipLimits();
        else if (kind === 3) { at += 2; ++importedGlobals; }
        else if (kind === 4) { at += 1; unsigned(); }
      }
    } else if (id === 6) {
      for (let count = unsigned(), index = 0; index < count; ++index) {
        const type = data[at++], mutable = data[at++];
        if (stack < 0 && type === 0x7f && mutable === 1) stack = importedGlobals + index;
        if (skipExpression() === null) return data;
      }
    } else if (id === 7) {
      exportStart = sectionStart;
      exportEnd = end;
      exportBody = body;
      for (let count = unsigned(); count > 0; --count) {
        const length = unsigned();
        if (decoder.decode(data.subarray(at, at + length)) === '__stack_pointer') return data;
        at += length;
        at += 1;
        unsigned();
      }
    }
    at = end;
  }
  if (stack < 0 || exportStart < 0) return data;
  const leb = value => {
    const out = [];
    do { let byte = value & 0x7f; value = Math.floor(value / 128); if (value) byte |= 0x80; out.push(byte); } while (value);
    return out;
  };
  at = exportBody;
  const count = unsigned();
  const entries = Array.prototype.slice.call(data.subarray(at, exportEnd));
  const name = Array.prototype.slice.call(encoder.encode('__stack_pointer'));
  const bodyBytes = leb(count + 1).concat(entries, leb(name.length), name, [3], leb(stack));
  const section = [7].concat(leb(bodyBytes.length), bodyBytes);
  const result = new Uint8Array(data.length - (exportEnd - exportStart) + section.length);
  result.set(data.subarray(0, exportStart), 0);
  result.set(section, exportStart);
  result.set(data.subarray(exportEnd), exportStart + section.length);
  return result;
}

// Instantiate a Tower module with the bridge and fibers. Bytes get the stack
// pointer export first, so that several fibers can wait at once. A module that
// exports asyncify_start_unwind gets fibers by asyncify. Other extensions, such
// as awaits of await.mjs, can come with them.
async function instantiate(source, {imports, print, start = true, extensions = []} = {}) {
  const module = source instanceof WebAssembly.Module ? source : await WebAssembly.compile(exportStackPointer(source));
  const asyncify = WebAssembly.Module.exports(module).some(({name}) => name === 'asyncify_start_unwind');
  const bridge = createBridge({print, extensions: [internals => fibers(internals, {asyncify}), ...extensions]});
  const instance = await WebAssembly.instantiate(module, bridge.imports(imports));
  bridge.attach(instance, module);
  if (start) bridge.start();
  return bridge;
}

export {exportStackPointer, fibers, instantiate};
