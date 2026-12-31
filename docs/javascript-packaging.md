# Packaging a JavaScript library

Use [the browser target](browser-programs.md) for an application. Use the
following modules from a **native Tower build program** when a library needs
more than one output format or needs to start a separate worker. The
application supplies its public names, option order and payloads.

## Build inputs and output

Read the [toolchain manifest](install.md#calling-tower-from-a-build-tool)
and use the SDK's `library/js` directory as the library root. Use forward
slashes even on Windows. The build-time text, JavaScript, compression and
Wasm utilities report fatal build errors to stderr and exit with status 1.
They accept trusted templates, compiler output and configuration. They
are unsuitable for validating arbitrary JavaScript or Wasm.

1. Compile a small module that imports `library.wasm_unpack` for Wasm.
   Export memory and `unpack_input`, `unpack`, `unpack_output`. This
   import-free decoder works with `library.packed_module`. Each string
   contains a four-byte little-endian size and raw DEFLATE data in an
   alphabet safe for a quoted string. The size limit is 256 MiB.
2. Compile the program and any separate Wasm payload. For an external
   link, `library.wasm_package` reads imports and exports, selects a
   public export list, appends the imported memory size and connects
   a worker's JS bridge through a named section. Use the same section
   names in the JS adapters. `wasm_ir_exports` and
   `wasm_ir_declarations` read Tower's ordinary LLVM output for LTO.
   The first uses the export attributes that `--wasm-linker-exports`
   omits. Choose that switch only if you supply the export list yourself.
3. Use `library.javascript_package` to generate a template. For example,
   with one factory whose argument defaults to an empty options object,

```tower
var keys: u8*[2] = {"mode", "wasm"};
var factory: JsPackedFactory = {
    name: "create", entry: "create_instance", keys: &keys[0],
    count: countof(keys), optional: true, ..default
};
var source: ByteBuffer = default;
defer bytes_dispose(&source);
js_packed_entry(&source, "example", "boot", "example.memory", &factory, 1);
```

The factory reads the keys in order before its first await. The exported
function receives the captured values, and with `forward_options` it also
receives the original object. A missing `wasm` value selects the package
payload. The default export contains the same named factories.

4. Supply a reader of type `function(bool, u8*, ByteBuffer*)` to
   `js_program`. The callback fills the given buffer with the source bytes
   for a path, including generated templates, and returns success. Pass
   the SDK library root, entry path, `JsFormat.Module`, `JsFormat.CommonJs`
   or `JsFormat.Script`, a global name for a script with exports (otherwise
   null), a minification flag, and the output buffer. The linker handles
   named imports, side-effect imports and named export lists with explicit
   semicolons. Paths start with `./` or `tower:js/`. Use acyclic modules and
   ordinary identifiers. The lexer checks that removing comments and
   whitespace preserves the token sequence.
5. Call `js_substitute` on the linked source with a `Placeholders` table.
   Use `placeholders_set` for the quoted version (`$build_version`), base64
   decoder (`$build_decoder`) and compressed program and payload
   (`$build_glue` and `$build_wasm`). `js_embedded_literal` produces the
   quoted base64 or compressed string. `js_asset_url` offers an external ES
   module asset instead. Release the table with `placeholders_dispose`.
   `js_worker_adapter`, `js_register_wasm` and `js_commonjs_alias` also
   write templates. Only pass trusted expressions as callback arguments.
   Run `js_check_es2019` on output for older bundlers.

Use `browser_module_page` from `library.browser_output` for a page that
loads a module. Supply either the module source or its URL. An external
URL supports pages whose Content Security Policy forbids inline script.

## Testing

`library.js.testing` runs a suite in a JS bridge instance. Register tests,
groups, hooks and mocks in the callback to `run_test_file` or `run_tests`.
Run one registry at a time. `library.js.assertions` compares integer
arguments before any conversion to JS numbers. `library.js.values` supplies
the shared value and text helpers.

For isolation, add each test image to a fresh `TestRunner` from
`library.js.test_runner` with a display name and timeout in milliseconds
(zero disables the timeout). Await `run` with a Node launcher, environment
and positive concurrency limit. Then dispose the runner. It reports files
in registration order. Use `TOWER_TEST_NAME_PATTERN` and
`TOWER_TEST_SKIP_PATTERN` to filter by name. Child processes use
`TOWER_TEST_REPORTER=events` to send their results.

`library.js.test_server` serves test assets on loopback and launches
headless Playwright browsers. Call `close` once after the last request.
The close waits for sockets and releases the server's handles. See the
[JS bridge tests](../scaffolding/tests/js_bridge/testing_checks.tower)
and [packaging tests](../scaffolding/library/javascript_package_test.tower).
