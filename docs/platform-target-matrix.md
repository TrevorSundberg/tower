# Platform target matrix

Runs on Debian 12 x86-64 at source revision `23a8667675aa86378095b67ce3bb299f0c475b65` unless a different revision is listed. Each result covers the named check only. Cross-linking or emulated execution does not qualify a compiler installation on another OS or CPU. See also the [native installation requirements](bootstrap-distribution.md#native-build-and-package-checks) and [CI platform inventory](ci/platform-checks.md).

| Target | Check | Runner | Result |
| --- | --- | --- | --- |
| Linux x64 | Relocated development compiler: interpret, object emission, library link, execution, successor rebuild | x86-64, LLVM 19.1.7 installed | Pass |
| Linux x64 | Standalone compiler, package-only tool path | Strict `verify_compiler` on x86-64 | Fail at `link`: `Cannot find tool: clang`. Clean offline OS test not run. |
| Linux ARM64 | Raw and optimized hosted ELF (Tower and LLD); `examples/memory.tower` compiled by the installed x64 compiler | QEMU user 7.2.22, Debian AArch64 sysroot | Pass under emulation; native run not performed |
| Wasm / WASI | Parser, semantic and graph/fast trials in `check_core wasi` | WASI SDK 34, Node with `scaffolding/tests/host-wasi.mjs` | Pass |
| Wasm / WASI | Run the CLI's `--target wasm32-wasi` output for `examples/memory.tower` as a WASI command | Same Node WASI host | Fail to instantiate: imports `tower.print`, exports `tower_main`, not `_start` |
| Wasm / browser | Full desktop and mobile release suite | Locked Playwright Chromium, RTX 5060 Ti | Pass on tree `2a232032f5a59621501036a27a0bf77a33b343a8` (base `6b18ce88a`): 215 passed, two skipped; all 233 deployed assets verified |
| Windows x64 | Installed compiler, PE execution and Windows examples | Native Windows | Not run here |
| macOS x64 / arm64 | Installed compiler, Mach-O execution and Cocoa examples | Native Intel / Apple silicon | Not run here |

## Reproduce the Linux checks

The development archive `build/agent-bootstrap-linux-x64.tar.gz` has SHA-256 `61c961fa66b8fe3c786b8001c4b11c5212109f18e805cf7584c0b5a7a34b138c`. All 143 entries in `linux-x64/SHA256SUMS` verified after installation in `/tmp/Tower Installed x64`. The installed `towerc` and its clean successor both hash to `14439874be8faf81531bee40d35e558cb5e34c04ffe4bd455ef4d505b19d0c46`. This executable needs system `libLLVM.so.19.1`.

From the checkout, with `verify_compiler` built as described in the installation guide and new output directories:

```sh
root='/tmp/Tower Installed x64'
compiler="$root/linux-x64/towerc"
export PATH="/usr/lib/llvm-19/bin:$PATH"
build/tools/bin/verify_compiler "$compiler" "$PWD/scaffolding/tests" "$root/development" development
TOWER_BOOTSTRAP_COMPILER="$compiler" TOWER_BUILD_JOBS=4 bash playground/scripts/build_linux_x64.sh "$root/successor"
cmp "$compiler" "$root/successor/towerc"
# Separate strict verdict: no development tools on the child PATH.
build/tools/bin/verify_compiler "$compiler" "$PWD/scaffolding/tests" "$root/restricted"
```

For ARM64, verify the hosted-ELF archive's adjacent checksum before extracting it. In its `arm64/` directory check `REVISION`, `ARCH` and `sha256sum -c SHA256SUMS`. For each of `tower-raw`, `tower-optimized`, `reference-raw` and `reference-optimized`, set the user execute bit as the native consumer does, then run `TOWER_HOSTED_CHECK=environment qemu-aarch64 -L /usr/aarch64-linux-gnu ./IMAGE hosted`. All four exited zero and printed the two expected lines from `playground/scripts/check-hosted-elf.sh`: the hosted libc/unwind/dynamic-export check and the finalizer-order check.

```sh
"$compiler" scaffolding/examples/memory.tower --target aarch64-unknown-linux-gnu --sysroot /usr/aarch64-linux-gnu -o "$root/memory-arm64"
qemu-aarch64 -L /usr/aarch64-linux-gnu "$root/memory-arm64" > "$root/memory.stdout"
diff -u scaffolding/examples/memory.expected "$root/memory.stdout"
```
