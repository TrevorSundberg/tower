// Optional fibers for Tower modules (library/js_async.tower): Tower code that
// waits for promises with JavaScript Promise Integration (WebAssembly.Suspending
// and WebAssembly.promising). The core bridge (bridge.mjs) needs none of this.
// Programs that use js_async, such as tests, import `instantiate` from here
// instead of bridge.mjs. ES2019 syntax, like the core.
import {createBridge} from './bridge.mjs';

const FAILED = 0, UNDEFINED = 1;
const FIBER_STACK_BYTES = 1 << 18;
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
function fibers(internals) {
  const {root, createContext, env, attached, slot, put, get, fail, takeException, closeScope} = internals;
  const running = new Map();  // id -> fiber
  let nextFiber = 1, waiting = 0, rootStack = 0, stackPointer = null, promisingCallback = null;
  attached.push(exports => {
    stackPointer = exports.__stack_pointer instanceof WebAssembly.Global ? exports.__stack_pointer : null;
    rootStack = stackPointer ? stackPointer.value : 0;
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
    if (!fiber.returned) throw threw ? error : new Error('A Tower fiber ended without its result');
    if (fiber.failed) throw fiber.error;
    return fiber.result;
  }
  // Starts callback(word, argument) as a fiber; the result is a promise for its result.
  function startFiber(callback, word, argument, putArgument) {
    const exports = internals.exports;
    if (typeof WebAssembly.promising !== 'function' || !exports.jsb_async_callback)
      throw new TypeError('This JavaScript engine cannot suspend WebAssembly (no WebAssembly.promising)');
    if (!stackPointer && waiting)
      throw new Error('Tower fibers can wait at the same time only when the module exports __stack_pointer');
    const fiber = {id: nextFiber++, context: createContext(), outer: internals.current, outerStack: 0, stack: 0, top: 0,
      suspended: false, done: false, returned: false, ok: false, value: undefined, result: undefined, failed: false, error: undefined};
    if (stackPointer) {
      fiber.stack = exports.jsb_stack_reserve(FIBER_STACK_BYTES) >>> 0;
      if (!fiber.stack) throw new RangeError('No memory for the stack of a Tower fiber');
      fiber.outerStack = stackPointer.value;
    }
    fiber.context.fiber = fiber;
    fiber.context.marks.push(0);  // the fiber's own scope, closed when it ends
    running.set(fiber.id, fiber);
    const outer = internals.current;
    internals.current = fiber.context;
    if (stackPointer) stackPointer.value = fiber.stack + FIBER_STACK_BYTES;
    let promise;
    try {
      if (!promisingCallback) promisingCallback = WebAssembly.promising(exports.jsb_async_callback);
      promise = promisingCallback(callback, word, putArgument ? put(argument) : argument);
    } catch (error) {
      promise = Promise.reject(error);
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
  // Without JavaScript Promise Integration no fiber exists, and nothing waits.
  env.jsb_await = typeof WebAssembly.Suspending === 'function' ? new WebAssembly.Suspending(awaitValue) : () => 0;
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
// pointer export first, so that several fibers can wait at once.
async function instantiate(source, {imports, print, start = true} = {}) {
  const bridge = createBridge({print, extensions: [fibers]});
  const module = source instanceof WebAssembly.Module ? source : await WebAssembly.compile(exportStackPointer(source));
  const instance = await WebAssembly.instantiate(module, bridge.imports(imports));
  bridge.attach(instance, module);
  if (start) bridge.start();
  return bridge;
}

export {exportStackPointer, fibers, instantiate};
