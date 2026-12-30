// Host boundary for applications that must load a compressed Wasm image
// before Tower itself is available. The decoder is a Base64 module with
// memory and unpack_input(size), unpack(size), unpack_output() exports.
// program is its input text. wasm is either another input or a URL.
// The entry receives the host services, including an optional compilation
// promise. The caller decides when the second module is worth preloading.
import { instantiate } from "./bridge.mjs";

function packedLibrary({ name, entry, version, memorySection, decoderText, program, wasm }) {
  var realm;
  var decoder;
  function unpackWith(decoder, text) {
    var n = text.length, at = decoder.unpack_input(n);
    if (!at) throw new Error(name + ": no memory to unpack the embedded module");
    var view = new Uint8Array(decoder.memory.buffer, at, n);
    if (typeof TextEncoder === "function") new TextEncoder().encodeInto(text, view);
    else for (var i = 0; i < n; i++) view[i] = text.charCodeAt(i);
    var size = decoder.unpack(n);
    if (size < 0) throw new Error(name + ": the embedded module is damaged");
    return new Uint8Array(decoder.memory.buffer, decoder.unpack_output(), size).slice();
  }
  // Some engines restrict the size of modules compiled synchronously.
  function decoderModule() {
    var text = atob(decoderText), n = text.length, bytes = new Uint8Array(n);
    for (var i = 0; i < n; i++) bytes[i] = text.charCodeAt(i);
    try {
      return Promise.resolve(new WebAssembly.Module(bytes));
    } catch (error) {
      if (!(error instanceof RangeError)) throw error;
      return WebAssembly.compile(bytes);
    }
  }
  function unpack(text) {
    return unpackWith(new WebAssembly.Instance(decoder).exports, text);
  }
  // An optional custom section gives the little-endian initial page count.
  // Clear the decoder's memory for reuse in the main program. This leaves
  // an extra fast Wasm memory available to workers in WebKit.
  function instantiateModule(module, memory) {
    var pages = memorySection && module instanceof WebAssembly.Module && WebAssembly.Module.customSections(module, memorySection)[0];
    if (!pages) return instantiate(module);
    var initial = new DataView(pages).getUint32(0, true);
    if (memory) {
      if (initial > memory.buffer.byteLength / 65536) memory.grow(initial - memory.buffer.byteLength / 65536);
      new Uint8Array(memory.buffer).fill(0);
    } else {
      memory = new WebAssembly.Memory({ initial: initial });
    }
    return instantiate(module, { imports: { env: { memory: memory } } });
  }
  function start(embedded) {
    if (!realm) {
      var early;
      realm = decoderModule().then(function (module) {
        decoder = module;
        var first = new WebAssembly.Instance(module).exports;
        var glue = WebAssembly.compile(unpackWith(first, program));
        if (embedded && typeof wasm === "string") {
          early = WebAssembly.compile(unpackWith(first, wasm));
          // A caller supplying its own module may never await this promise.
          early.catch(function () {});
        }
        return glue.then(function (glue) { return instantiateModule(glue, first.memory); });
      }).then(function (bridge) {
        bridge.call(entry, { instantiate: instantiateModule, version: version, wasm: wasm, early: early, unpack: unpack, exports: bridge.exports });
        return bridge;
      });
      // Permit a later retry after a failed initialization.
      realm.catch(function () { realm = undefined; });
    }
    return realm;
  }
  return start;
}

export { packedLibrary };
