// Generic JavaScript bridge for Tower WebAssembly modules (library/js.tower).
// It owns a table of JavaScript values addressed by u32 handles and exposes
// generic operations as `env.jsb_*` imports. API knowledge lives in Tower.
// No eval, no SharedArrayBuffer and no top-level await, so the same file
// works in browsers, workers, Node and under a strict Content-Security-Policy.
// Bundlers inline it, so it keeps to ES2019 syntax and plain named exports.
//
// Handles: 0 marks a failed operation (its exception is pending), 1-5 are
// undefined, null, true, false and globalThis. A handle with the high bit set
// carries a 31-bit integer. Bit 30 marks a permanent value (an interned string
// literal or a value made permanent). Other handles are slots. Slots made while Tower runs an export
// called through `call` or a callback are released when it returns, unless
// Tower kept them with jsb_keep.

const FAILED = 0, UNDEFINED = 1, NULL = 2, TRUE = 3, FALSE = 4, GLOBAL = 5;
const SMALL = 0x80000000, PERMANENT = 0x40000000, SMALL_MIN = -0x40000000, SMALL_MAX = 0x3fffffff;
const EMPTY = Symbol('released Tower handle');
const TYPES = ['undefined', 'null', 'boolean', 'number', 'bigint', 'string', 'symbol', 'function', 'object'];
const TYPE_FAILED = TYPES.length;
const ARRAYS = ['Int8Array', 'Uint8Array', 'Uint8ClampedArray', 'Int16Array', 'Uint16Array', 'Int32Array',
  'Uint32Array', 'Float32Array', 'Float64Array', 'BigInt64Array', 'BigUint64Array', 'ArrayBuffer', 'DataView'];
const UINT8 = 1, ARRAY_BUFFER = 11, DATA_VIEW = 12;
const ERRORS = ['Error', 'TypeError', 'RangeError', 'SyntaxError', 'ReferenceError', 'EvalError', 'URIError'];
// Text from Tower keeps a leading U+FEFF, which a TextDecoder drops by default.
const decoder = new TextDecoder('utf-8', {ignoreBOM: true}), encoder = new TextEncoder();
// The tag of Object.prototype.toString: "VideoFrame", "HTMLCanvasElement", ...
const brand = value => Object.prototype.toString.call(value).slice(8, -1);
// A context holds a stack of handle scopes, as (handle, generation) pairs
// made inside open scopes, and the pending exception. Code that JavaScript
// calls runs in the root context; an extension such as library/js/fibers.mjs
// can give interleaving code contexts of its own. `entries` counts the
// entries running in the context.
const createContext = () => ({log: [], marks: [], pending: false, exception: undefined, entries: 0});

// `extensions` are functions that receive the bridge's internals (see the end
// of createBridge) and may add imports. The core needs none.
function createBridge({print = text => console.log(text), extensions = []} = {}) {
  const values = [EMPTY, undefined, null, true, false, globalThis];
  const generations = [0, 0, 0, 0, 0, 0];
  const free = [];
  const permanent = [];        // values of permanent handles
  const names = new Map();     // address of a static NUL-terminated string -> text
  const literals = new Map();  // address of a static NUL-terminated string -> permanent handle
  const views = new Map();     // handle -> [kind, address, count] of a live memory view
  const foreign = new Map();   // handle -> [memory, kind, address, count] of a view of another memory
  const root = createContext();
  let current = root, live = 0, printed = '';
  let module, exports, memory, u8 = new Uint8Array(0), i32 = new Int32Array(0);

  function refresh() {
    const buffer = memory.buffer;
    u8 = new Uint8Array(buffer);
    i32 = new Int32Array(buffer);
    for (const [handle, [kind, address, count]] of views) values[handle] = memoryView(kind, address, count);
  }
  // Growing memory detaches the previous buffer, which empties every view of it.
  function bytes() {
    if (u8.byteLength === 0) refresh();
    return u8;
  }
  function words() {
    if (u8.byteLength === 0) refresh();
    return i32;
  }
  function memoryView(kind, address, count) {
    const Type = globalThis[ARRAYS[kind]];
    if (kind === ARRAY_BUFFER || typeof Type !== 'function') throw new TypeError('Unsupported memory view kind ' + kind);
    return new Type(memory.buffer, address, count);
  }

  function slot(value) {
    const handle = free.length ? free.pop() : values.length;
    values[handle] = value;
    const generation = generations[handle] = ((generations[handle] | 0) + 1) | 0;
    if (current.marks.length) current.log.push(handle, generation);
    ++live;
    return handle;
  }
  function put(value) {
    switch (typeof value) {
      case 'undefined': return UNDEFINED;
      case 'boolean': return value ? TRUE : FALSE;
      case 'number':
        if ((value | 0) === value && value >= SMALL_MIN && value <= SMALL_MAX && (value !== 0 || 1 / value > 0))
          return (value & 0x7fffffff) | SMALL;
        break;
      case 'object': if (value === null) return NULL;
    }
    return slot(value);
  }
  function invalid(handle) {
    return new Error('Invalid or released Tower handle ' + (handle >>> 0));
  }
  function get(handle) {
    if (handle < 0) return (handle << 1) >> 1;
    if (handle >= PERMANENT) {
      const index = handle - PERMANENT;
      if (index >= permanent.length) throw invalid(handle);
      return permanent[index];
    }
    if (views.size !== 0 && u8.byteLength === 0) refresh();
    const value = values[handle];
    if (value === EMPTY || handle >= values.length) throw invalid(handle);
    if (foreign.size !== 0) {
      const view = foreign.get(handle);
      // Growing that memory detached the view's buffer: view its new buffer.
      if (view !== undefined && value.byteLength === 0 && view[3] !== 0) {
        const Type = globalThis[ARRAYS[view[1]]];
        return values[handle] = new Type(view[0].buffer, view[2], view[3]);
      }
    }
    return value;
  }
  function release(handle) {
    if (handle <= GLOBAL || handle >= PERMANENT || handle < 0) return;
    if (handle >= values.length || values[handle] === EMPTY) throw invalid(handle);
    values[handle] = EMPTY;
    if (views.size !== 0) views.delete(handle);
    if (foreign.size !== 0) foreign.delete(handle);
    free.push(handle);
    --live;
    // Releasing the newest slot of the innermost scope keeps the log short in
    // long entries that release what they make.
    const {log, marks} = current, end = log.length - 2;
    if (end >= 0 && log[end] === handle && end >= marks[marks.length - 1]) log.length = end;
  }
  // A kept slot outlives the scopes it was made in; release it explicitly.
  function keep(handle) {
    if (handle > GLOBAL && handle < PERMANENT) {
      if (handle >= values.length || values[handle] === EMPTY) throw invalid(handle);
      generations[handle] = (generations[handle] + 1) | 0;
    }
    return handle;
  }
  function openScope() {
    current.marks.push(current.log.length);
    return current.marks.length;
  }
  function closeScope(depth, owner = current) {
    const {log, marks} = owner;
    if (depth !== marks.length) throw new Error('Tower handle scopes closed out of order');
    const mark = marks.pop();
    for (let i = log.length - 2; i >= mark; i -= 2) {
      const handle = log[i];
      if (generations[handle] === log[i + 1] && values[handle] !== EMPTY) release(handle);
    }
    log.length = mark;
  }

  function fail(error) {
    current.pending = true;
    current.exception = error;
    return FAILED;
  }
  function takeException() {
    const error = current.pending ? current.exception : new Error('A Tower call failed without a JavaScript exception');
    current.pending = false;
    current.exception = undefined;
    return error;
  }
  // Run a Tower entry in its own scope and pending-exception state. A trap
  // unwinds Tower frames without running their cleanup, so scopes the entry
  // opened are closed here; returning with one open is reported.
  function run(entry) {
    const own = current, savedPending = own.pending, savedException = own.exception, depth = openScope();
    own.pending = false;
    own.exception = undefined;
    ++own.entries;
    let returned = false;
    try {
      const result = entry();
      returned = true;
      if (result === FAILED) throw takeException();
      return get(result);
    } finally {
      --own.entries;
      const unclosed = own.marks.length > depth;
      while (own.marks.length >= depth) closeScope(own.marks.length, own);
      own.pending = savedPending;
      own.exception = savedException;
      if (unclosed && returned) throw new Error('A Tower entry returned with a handle scope open');
    }
  }

  function decode(address, length) {
    const memory = bytes();
    if (length <= 16) {
      let text = '';
      for (let i = 0; i < length; ++i) {
        const byte = memory[address + i];
        if (byte >= 0x80) return decoder.decode(memory.subarray(address, address + length));
        text += String.fromCharCode(byte);
      }
      return text;
    }
    return decoder.decode(memory.subarray(address, address + length));
  }
  // Static names are string literals: immutable bytes at a fixed address.
  function name(address) {
    let text = names.get(address);
    if (text === undefined) {
      const memory = bytes(), end = memory.indexOf(0, address);
      if (end < 0) throw new RangeError('Unterminated Tower string literal');
      text = decode(address, end - address);
      names.set(address, text);
    }
    return text;
  }
  // The handles of an argument array in linear memory.
  function list(address, count) {
    const words_ = words(), base = address >>> 2, result = new Array(count);
    for (let i = 0; i < count; ++i) result[i] = words_[base + i];
    return result;
  }
  // Their values, or null when one of them failed.
  function argumentValues(handles) {
    const result = new Array(handles.length);
    for (let i = 0; i < handles.length; ++i) {
      if (handles[i] === FAILED) return null;
      result[i] = get(handles[i]);
    }
    return result;
  }
  // target[name], which must be a function.
  function method(target, address) {
    const key = name(address), found = target[key];
    if (typeof found !== 'function') throw new TypeError(brand(target) + '.' + key + ' is not a function');
    return found;
  }
  // target[name](...arguments), receiver(...arguments) with `this`, and new.
  function call(handle, address, handles) {
    if (!handle) return FAILED;
    try {
      const target = get(handle), found = method(target, address), args = argumentValues(handles);
      return args ? put(Reflect.apply(found, target, args)) : FAILED;
    } catch (error) { return fail(error); }
  }
  function invoke(handle, receiver, handles) {
    if (!handle || !receiver) return FAILED;
    try {
      const args = argumentValues(handles);
      return args ? put(Reflect.apply(get(handle), get(receiver), args)) : FAILED;
    } catch (error) { return fail(error); }
  }
  function construct(type, handles) {
    try {
      const args = argumentValues(handles);
      return args ? slot(Reflect.construct(type, args)) : FAILED;
    } catch (error) { return fail(error); }
  }
  function constructGlobal(address, handles) {
    try { return construct(globalThis[name(address)], handles); } catch (error) { return fail(error); }
  }
  // Release an argument the entry borrowed, unless Tower kept it: keep()
  // advances the slot's generation and takes the slot over.
  function releaseBorrowed(handle, generation) {
    if (handle > GLOBAL && handle < PERMANENT && values[handle] !== EMPTY && generations[handle] === generation) release(handle);
  }
  // Call a positional Tower callback with three borrowed arguments.
  function enter3(callback, context, a, b, c) {
    const first = put(a), second = put(b), third = put(c);
    const one = generations[first], two = generations[second], three = generations[third];
    try { return run(() => exports.jsb_callback3(callback, context, first, second, third)); }
    finally {
      releaseBorrowed(first, one);
      releaseBorrowed(second, two);
      releaseBorrowed(third, three);
    }
  }
  // Call a Tower callback with one borrowed argument.
  function enter(callback, context, value) {
    const argument = put(value), generation = generations[argument];
    try { return run(() => exports.jsb_callback(callback, context, argument)); }
    finally { releaseBorrowed(argument, generation); }
  }

  const env = {
    jsb_release: release,
    jsb_keep: keep,
    jsb_dup(handle) {
      if (handle <= GLOBAL || handle >= PERMANENT || handle < 0) return handle;
      const copy = slot(get(handle)), view = views.get(handle), other = foreign.get(handle);
      if (view) views.set(copy, view);
      if (other) foreign.set(copy, other);
      return copy;
    },
    // A permanent copy of the value: never released, no slot, for values
    // cached for the life of the instance.
    jsb_permanent(handle) {
      if (handle <= GLOBAL || handle >= PERMANENT || handle < 0) return handle;
      permanent.push(get(handle));
      return PERMANENT + permanent.length - 1;
    },
    jsb_scope_open: openScope,
    jsb_scope_close: closeScope,
    jsb_live: () => live,
    jsb_exception: () => (current.pending ? put(takeException()) : FAILED),
    jsb_pending: () => (current.pending ? 1 : 0),
    jsb_throw(handle) {
      if (handle) fail(get(handle));
      return FAILED;
    },
    // Throw the pending exception into JavaScript now. Like a trap, it unwinds
    // Tower frames without running their cleanup; JavaScript receives the
    // original error object.
    jsb_rethrow() { throw takeException(); },
    jsb_error(kind, address, length, cause) {
      try {
        const Type = globalThis[ERRORS[kind]] || Error;
        const message = decode(address, length);
        return slot(cause === UNDEFINED || !cause ? new Type(message) : new Type(message, {cause: get(cause)}));
      } catch (error) { return fail(error); }
    },

    jsb_number: value => put(value),
    jsb_to_number(handle) {
      if (!handle) return NaN;
      try { return Number(get(handle)); } catch (error) { fail(error); return NaN; }
    },
    jsb_truthy: handle => (handle && get(handle) ? 1 : 0),
    jsb_typeof(handle) {
      if (!handle) return TYPE_FAILED;
      const value = get(handle);
      return value === null ? 1 : TYPES.indexOf(typeof value);
    },
    jsb_instanceof(handle, type) {
      if (!handle || !type) return 0;
      try { return get(handle) instanceof get(type) ? 1 : 0; } catch (error) { fail(error); return 0; }
    },
    jsb_instanceof_global(handle, address) {
      if (!handle) return 0;
      try {
        const Type = globalThis[name(address)];
        return typeof Type === 'function' && get(handle) instanceof Type ? 1 : 0;
      } catch (error) { fail(error); return 0; }
    },
    jsb_equals: (left, right) => (left && right && get(left) === get(right) ? 1 : 0),
    jsb_brand(handle) {
      if (!handle) return FAILED;
      try { return put(brand(get(handle))); } catch (error) { return fail(error); }
    },
    jsb_brand_is(handle, address) {
      if (!handle) return 0;
      try { return brand(get(handle)) === name(address) ? 1 : 0; } catch (error) { fail(error); return 0; }
    },
    jsb_equals_literal: (handle, address) => (handle && get(handle) === name(address) ? 1 : 0),

    jsb_string: (address, length) => slot(decode(address, length)),
    jsb_literal(address) {
      let handle = literals.get(address);
      if (handle === undefined) {
        handle = PERMANENT + permanent.length;
        permanent.push(name(address));
        literals.set(address, handle);
      }
      return handle;
    },
    jsb_to_string(handle) {
      if (!handle) return FAILED;
      try { return slot(String(get(handle))); } catch (error) { return fail(error); }
    },
    // UTF-8 length of the string (or of String(value)); the bytes are written
    // only when they fit. 0xffffffff reports an exception and 0xfffffffe an
    // object, whose String() may run other code: Tower, which may read twice,
    // converts it with jsb_to_string first.
    jsb_string_read(handle, address, capacity) {
      if (!handle) return -1;
      try {
        let text = get(handle);
        if (typeof text !== 'string') {
          if ((typeof text === 'object' && text !== null) || typeof text === 'function') return -2;
          text = String(text);
        }
        const memory = bytes();
        if (text.length <= capacity && text.length <= 64) {
          let i = 0;
          for (; i < text.length; ++i) {
            const unit = text.charCodeAt(i);
            if (unit >= 0x80) break;
            memory[address + i] = unit;
          }
          if (i === text.length) return i;
        }
        if (text.length * 3 <= capacity) return encoder.encodeInto(text, memory.subarray(address, address + capacity)).written;
        const encoded = encoder.encode(text);
        if (encoded.length <= capacity) memory.set(encoded, address);
        return encoded.length;
      } catch (error) { fail(error); return -1; }
    },

    jsb_object: () => slot({}),
    jsb_array: () => slot([]),
    jsb_global(address) {
      try { return put(globalThis[name(address)]); } catch (error) { return fail(error); }
    },
    jsb_get(handle, address) {
      if (!handle) return FAILED;
      try { return put(get(handle)[name(address)]); } catch (error) { return fail(error); }
    },
    jsb_set(handle, address, value) {
      if (!handle || !value) return 0;
      try { get(handle)[name(address)] = get(value); return 1; } catch (error) { fail(error); return 0; }
    },
    jsb_get_key(handle, key) {
      if (!handle || !key) return FAILED;
      try { return put(get(handle)[get(key)]); } catch (error) { return fail(error); }
    },
    jsb_set_key(handle, key, value) {
      if (!handle || !key || !value) return 0;
      try { get(handle)[get(key)] = get(value); return 1; } catch (error) { fail(error); return 0; }
    },
    jsb_get_index(handle, index) {
      if (!handle) return FAILED;
      try { return put(get(handle)[index >>> 0]); } catch (error) { return fail(error); }
    },
    jsb_set_index(handle, index, value) {
      if (!handle || !value) return 0;
      try { get(handle)[index >>> 0] = get(value); return 1; } catch (error) { fail(error); return 0; }
    },
    jsb_has(handle, address) {
      if (!handle) return 0;
      try { return name(address) in Object(get(handle)) ? 1 : 0; } catch (error) { fail(error); return 0; }
    },
    jsb_delete(handle, address) {
      if (!handle) return 0;
      try { return delete get(handle)[name(address)] ? 1 : 0; } catch (error) { fail(error); return 0; }
    },
    jsb_get_number(handle, address) {
      if (!handle) return NaN;
      try { return Number(get(handle)[name(address)]); } catch (error) { fail(error); return NaN; }
    },
    jsb_set_number(handle, address, value) {
      if (!handle) return 0;
      try { get(handle)[name(address)] = value; return 1; } catch (error) { fail(error); return 0; }
    },
    jsb_length(handle) {
      if (!handle) return 0;
      try { return get(handle).length >>> 0; } catch (error) { fail(error); return 0; }
    },
    jsb_uint8_length(handle) {
      if (!handle) return -1;
      try {
        const value = get(handle), Type = globalThis.Uint8Array;
        return typeof Type === 'function' && value instanceof Type ? value.length : -1;
      } catch (error) { fail(error); return -1; }
    },
    jsb_push(handle, value) {
      if (!handle || !value) return 0;
      try { get(handle).push(get(value)); return 1; } catch (error) { fail(error); return 0; }
    },
    jsb_keys(handle) {
      if (!handle) return FAILED;
      try { return slot(Object.keys(get(handle))); } catch (error) { return fail(error); }
    },

    // Up to four arguments pass as handles; more as an array of `count`
    // handles in linear memory.
    jsb_call: (handle, address, argumentsAddress, count) => call(handle, address, list(argumentsAddress, count)),
    jsb_call0(handle, address) {
      if (!handle) return FAILED;
      try { const target = get(handle); return put(method(target, address).call(target)); } catch (error) { return fail(error); }
    },
    jsb_call1(handle, address, a) {
      if (!handle || !a) return FAILED;
      try { const target = get(handle); return put(method(target, address).call(target, get(a))); } catch (error) { return fail(error); }
    },
    jsb_call2(handle, address, a, b) {
      if (!handle || !a || !b) return FAILED;
      try {
        const target = get(handle);
        return put(method(target, address).call(target, get(a), get(b)));
      } catch (error) { return fail(error); }
    },
    jsb_call2_kept(handle, address, a, b) {
      if (!handle || !a || !b) return FAILED;
      try {
        const target = get(handle);
        return keep(put(method(target, address).call(target, get(a), get(b))));
      } catch (error) { return fail(error); }
    },
    jsb_call3(handle, address, a, b, c) {
      if (!handle || !a || !b || !c) return FAILED;
      try {
        const target = get(handle);
        return put(method(target, address).call(target, get(a), get(b), get(c)));
      } catch (error) { return fail(error); }
    },
    jsb_call4(handle, address, a, b, c, d) {
      if (!handle || !a || !b || !c || !d) return FAILED;
      try {
        const target = get(handle);
        return put(method(target, address).call(target, get(a), get(b), get(c), get(d)));
      } catch (error) { return fail(error); }
    },
    // The same, with the result as a number and no handle.
    jsb_call_number0(handle, address) {
      if (!handle) return NaN;
      try { const target = get(handle); return Number(method(target, address).call(target)); } catch (error) { fail(error); return NaN; }
    },
    jsb_call_number1(handle, address, a) {
      if (!handle || !a) return NaN;
      try { const target = get(handle); return Number(method(target, address).call(target, get(a))); } catch (error) { fail(error); return NaN; }
    },
    jsb_call_number2(handle, address, a, b) {
      if (!handle || !a || !b) return NaN;
      try {
        const target = get(handle);
        return Number(method(target, address).call(target, get(a), get(b)));
      } catch (error) { fail(error); return NaN; }
    },
    jsb_call_number3(handle, address, a, b, c) {
      if (!handle || !a || !b || !c) return NaN;
      try {
        const target = get(handle);
        return Number(method(target, address).call(target, get(a), get(b), get(c)));
      } catch (error) { fail(error); return NaN; }
    },
    jsb_call_number4(handle, address, a, b, c, d) {
      if (!handle || !a || !b || !c || !d) return NaN;
      try {
        const target = get(handle);
        return Number(method(target, address).call(target, get(a), get(b), get(c), get(d)));
      } catch (error) { fail(error); return NaN; }
    },
    jsb_call_number(handle, address, argumentsAddress, count) {
      if (!handle) return NaN;
      try {
        const target = get(handle), found = method(target, address), args = argumentValues(list(argumentsAddress, count));
        return args ? Number(Reflect.apply(found, target, args)) : NaN;
      } catch (error) { fail(error); return NaN; }
    },
    jsb_invoke: (handle, receiver, argumentsAddress, count) => invoke(handle, receiver, list(argumentsAddress, count)),
    jsb_invoke0(handle) {
      if (!handle) return FAILED;
      try { return put(get(handle)()); } catch (error) { return fail(error); }
    },
    jsb_invoke1(handle, a) {
      if (!handle || !a) return FAILED;
      try { return put(get(handle)(get(a))); } catch (error) { return fail(error); }
    },
    jsb_invoke2(handle, a, b) {
      if (!handle || !a || !b) return FAILED;
      try { return put(get(handle)(get(a), get(b))); } catch (error) { return fail(error); }
    },
    jsb_construct(handle, argumentsAddress, count) {
      if (!handle) return FAILED;
      try { return construct(get(handle), list(argumentsAddress, count)); } catch (error) { return fail(error); }
    },
    jsb_construct_global: (address, argumentsAddress, count) => constructGlobal(address, list(argumentsAddress, count)),
    jsb_new0(address) {
      try { return slot(new globalThis[name(address)]()); } catch (error) { return fail(error); }
    },
    jsb_new1(address, a) {
      if (!a) return FAILED;
      try { return slot(new globalThis[name(address)](get(a))); } catch (error) { return fail(error); }
    },
    jsb_new2(address, a, b) {
      if (!a || !b) return FAILED;
      try { return slot(new globalThis[name(address)](get(a), get(b))); } catch (error) { return fail(error); }
    },
    jsb_new3(address, a, b, c) {
      if (!a || !b || !c) return FAILED;
      try { return slot(new globalThis[name(address)](get(a), get(b), get(c))); } catch (error) { return fail(error); }
    },

    // A copy of `count` elements of linear memory as a new typed array or ArrayBuffer.
    jsb_typed_copy(kind, address, count) {
      try {
        if (kind === ARRAY_BUFFER) return slot(bytes().slice(address, address + count).buffer);
        if (kind === UINT8) return slot(bytes().slice(address, address + count));
        if (kind === DATA_VIEW) return slot(new DataView(bytes().slice(address, address + count).buffer));
        const Type = globalThis[ARRAYS[kind]];
        return slot(new Type(bytes().slice(address, address + count * Type.BYTES_PER_ELEMENT).buffer));
      } catch (error) { return fail(error); }
    },
    // A live view of another instance's WebAssembly.Memory, re-created when
    // that memory grows.
    jsb_typed_view_of(memory, kind, address, count) {
      if (!memory) return FAILED;
      try {
        const source = get(memory), Type = globalThis[ARRAYS[kind]];
        if (kind === ARRAY_BUFFER || typeof Type !== 'function') throw new TypeError('Unsupported memory view kind ' + kind);
        const handle = slot(new Type(source.buffer, address, count));
        foreign.set(handle, [source, kind, address, count]);
        return handle;
      } catch (error) { return fail(error); }
    },
    // A live view of linear memory. The bridge re-creates it after memory grows.
    jsb_typed_view(kind, address, count) {
      try {
        bytes();
        const handle = slot(memoryView(kind, address, count));
        views.set(handle, [kind, address, count]);
        return handle;
      } catch (error) { return fail(error); }
    },
    // Copy up to `length` bytes, starting `offset` bytes into an ArrayBuffer,
    // SharedArrayBuffer or view (of any realm), into linear memory. Returns the
    // number of bytes copied.
    jsb_bytes_read(handle, offset, address, length) {
      if (!handle) return 0;
      try {
        const value = get(handle);
        const source = ArrayBuffer.isView(value) ? new Uint8Array(value.buffer, value.byteOffset, value.byteLength) :
          new Uint8Array(value);
        const start = Math.min(offset >>> 0, source.length);
        const count = Math.min(length >>> 0, source.length - start);
        bytes().set(source.subarray(start, start + count), address);
        return count;
      } catch (error) { fail(error); return 0; }
    },
    jsb_byte_length(handle) {
      if (!handle) return 0;
      try { return Number(get(handle).byteLength || 0) >>> 0; } catch (error) { fail(error); return 0; }
    },

    // Methods keep the value itself, so releasing the original slot is safe.
    // A default parameter sets the displayed arity without dropping arguments.
    jsb_bound_method(address, length, callback, context, handle) {
      if (!handle) return FAILED;
      if (!callback) return fail(new TypeError('A Tower callback is null'));
      if (length < 0 || length > 2) return fail(new RangeError('Expected a method length from 0 to 2'));
      try {
        const owner = get(handle), key = name(address);
        if (!length) return slot({[key](a = undefined, b) { return enter3(callback, context, owner, a, b); }}[key]);
        if (length === 1) return slot({[key](a, b = undefined) { return enter3(callback, context, owner, a, b); }}[key]);
        return slot({[key](a, b) { return enter3(callback, context, owner, a, b); }}[key]);
      } catch (error) { return fail(error); }
    },
    jsb_define_forwarded(target, address, handle, setter, context) {
      if (!target || !handle) return 0;
      try {
        const owner = get(handle), key = name(address);
        const descriptor = {
          configurable: true, enumerable: true,
          get() { return owner[key]; },
          set(value) { return enter3(setter, context, owner, value, undefined); }
        };
        if (!setter) descriptor.set = undefined;
        Object.defineProperty(get(target), key, descriptor);
        return 1;
      } catch (error) { fail(error); return 0; }
    },
    // A JavaScript function whose first three arguments go to a Tower
    // `function(JsValue, usize, JsValue, JsValue, JsValue)`.
    jsb_function3(callback, context) {
      if (!callback) return fail(new TypeError('A Tower callback is null'));
      return slot((a, b, c) => enter3(callback, context, a, b, c));
    },
    // A JavaScript function that calls a Tower `function(JsValue, usize, JsValue)`.
    // Mode 0 passes the first argument, mode 1 an array of all arguments.
    jsb_function(callback, context, mode) {
      if (!callback) return fail(new TypeError('A Tower callback is null'));
      return slot(mode === 1 ? (...args) => enter(callback, context, args) : value => enter(callback, context, value));
    },
    jsb_promise(resolveAddress, rejectAddress) {
      let resolve, reject;
      const promise = new Promise((fulfilled, rejected) => { resolve = fulfilled; reject = rejected; });
      const resolveHandle = slot(resolve), rejectHandle = slot(reject), words_ = words();
      words_[resolveAddress >>> 2] = resolveHandle;
      words_[rejectAddress >>> 2] = rejectHandle;
      return slot(promise);
    },
    jsb_then(handle, fulfilled, rejected, context) {
      if (!handle) return FAILED;
      try {
        return slot(Promise.resolve(get(handle)).then(
          fulfilled ? value => enter(fulfilled, context, value) : undefined,
          rejected ? error => enter(rejected, context, error) : undefined));
      } catch (error) { return fail(error); }
    },

    jsb_module: () => put(module),
    jsb_memory: () => put(memory),
  };

  const tower = {
    print(kind, bits, pointerBytes) {
      const text = kind === 256 ? decode(Number(bits), pointerBytes) :
        kind === 3 ? '0x' + BigInt.asUintN(pointerBytes * 8, bits).toString(16).padStart(pointerBytes * 2, '0') :
        kind === 2 ? (bits ? 'true' : 'false') : kind === 0 ? BigInt.asIntN(32, bits) : kind === 6 ? BigInt.asIntN(64, bits) :
        kind === 12 ? BigInt.asIntN(8, bits) : kind === 13 ? BigInt.asIntN(16, bits) : BigInt.asUintN(64, bits);
      printed += String(text) + '\n';
      let line;
      while ((line = printed.indexOf('\n')) >= 0) {
        print(printed.slice(0, line));
        printed = printed.slice(line + 1);
      }
    },
    trap(message, offset) {
      const memory = bytes(), end = memory.indexOf(0, message);
      const error = new WebAssembly.RuntimeError(end < 0 ? 'Tower trap' : decode(message, end - message));
      error.towerOffset = offset >>> 0;
      throw error;
    },
  };

  // What an extension may use and change: it can add or wrap imports in env,
  // switch the current context, and register functions called by attach.
  const attached = [];
  const internals = {
    root, createContext, env, attached, slot, put, get, release, fail, takeException, openScope, closeScope, run, enter,
    get current() { return current; },
    set current(context) { current = context; },
    get exports() { return exports; },
  };
  for (const extend of extensions) extend(internals);

  return {
    imports(extra = {}) {
      return {...extra, env: {...env, ...extra.env}, tower: {...tower, ...extra.tower}};
    },
    attach(instance, source) {
      module = source;
      exports = instance.exports;
      memory = exports.memory;
      refresh();
      for (const notify of attached) notify(exports);
    },
    get exports() { return exports; },
    get module() { return module; },
    get memory() { return memory; },
    get live() { return live; },
    put,
    get,
    keep,
    release,
    // Call a Tower export with JavaScript values in a fresh handle scope.
    // Arguments are borrowed for the call. A failed result throws the
    // pending exception; otherwise the result's value is returned.
    call(exportName, ...args) {
      const handles = args.map(put), kept = handles.map(handle => generations[handle]);
      try { return run(() => exports[exportName](...handles)); }
      finally { handles.forEach((handle, index) => releaseBorrowed(handle, kept[index])); }
    },
    // Run tower_main, which initializes module globals, in a handle scope.
    start() {
      if (exports.tower_main) run(() => (exports.tower_main(), UNDEFINED));
    },
  };
}

// Compile (if needed) and instantiate a Tower module with the bridge imports.
async function instantiate(source, {imports, print, start = true, extensions} = {}) {
  const bridge = createBridge({print, extensions});
  const module = source instanceof WebAssembly.Module ? source : await WebAssembly.compile(source);
  const instance = await WebAssembly.instantiate(module, bridge.imports(imports));
  bridge.attach(instance, module);
  if (start) bridge.start();
  return bridge;
}

export {createBridge, instantiate};
