# Dynamic imports

`import dynamic rules;` compiles `rules.tower` into the program like any import
and installs it beside the executable. While the program runs, saving the
installed file reloads the function. The next call to `rules.score` uses the new code.
`calls` keeps its value. Use the Playground or the native development
compiler for this example. The [offline Debian 12 kit](../../../docs/platform-target-matrix.md#offline-linux-x64-compiler-candidate)
also supports it. The portable download cannot reload modules.

```sh
mkdir -p build/dynamic_reload
tower scaffolding/examples/dynamic_reload/main.tower -o build/dynamic_reload/dynamic_reload
build/dynamic_reload/dynamic_reload
```

For Windows or macOS pass `--target x86_64-pc-windows-msvc` or
`--target arm64-apple-macos11`. See [modules](../../../docs/modules.md) for
the LLVM library each one ships.

Edit `build/dynamic_reload/rules.tower` while it prints, for example change
`+ 1` to `+ 2`. Standard error reports each reload and the optimized build
that follows. A compile error, or a change to the signature of a function the
program calls, keeps the running code and reports why. `TOWER_DYNAMIC=0` turns
watching off. `TOWER_DYNAMIC=quiet` reports only failures.

Eligible calls run in Fast while native code builds. Native code first
runs unoptimized and switches to optimized code on a subsequent call.
`TOWER_DYNAMIC_TIER=fast` keeps eligible versions in Fast, which evaluates
floating-point operations deterministically. Both native builds honor
`--numeric-semantics`. Use `TOWER_DYNAMIC_TIER=native` to stay in native
code. With `--array-bounds checked`, edits always run natively and a forced
Fast tier emits a warning.

In the Playground, choose the Dynamic reload example and the WebAssembly
target, and edit `rules.tower` while the program prints. Its module variable
keeps "Record ordinary script calls" from replaying calls, so the program runs
live. `playground/tests/browser/dynamic-reload.spec.mjs` makes the
same checks there.

`scaffolding/tests/dynamic_reload_driver.tower` tests this example end to end:
run in the install directory, it starts the program, saves edits to
`rules.tower` and checks the program's scores and reports, then prints the
save-to-output latencies. `DYNAMIC_RELOAD_LAUNCHER` runs the program under
another command, such as `qemu-aarch64` or `wine64`, and
`DYNAMIC_RELOAD_PROGRAM` names it, such as `dynamic_reload.exe`.
