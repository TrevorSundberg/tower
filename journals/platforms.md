# Platforms handoff · 11 December 2026

The owner ended the standalone Platforms role. The receiving role is **Library + Intgine + Modules + Platforms**, on the Library machine. At shutdown the tracked checkout was clean. All local qualification, guest, browser and Wine processes had exited. The Jenkins and Pages monitor PIDs had exited as well.

## Work at shutdown

The last task was to make the Linux x64 compiler usable on an offline Debian 12 machine without installing host LLVM or Clang. Commit `a4b30d201c33c416cdaaebebe839a2cd791d2eb2` is on `main`. It adds `package_bootstrap --offline-debian12`, bundles the compiler dependencies and host link inputs, and runs strict verification in the native CI lane. The qualified archive contains 206 files and records 19 Debian packages.

An ordinary user in an offline Debian x64 QEMU guest relocated the package to a path containing spaces. All 24 compiler checks passed. Direct object linking produced a program that printed `42`, and removing `crti.o` triggered the expected diagnostic. Nine examples matched expected output in both interpreted and compiled modes. All 34 tests in the 16 example companion files passed. The compiler in that guest also built all nine examples for each of Windows x64, Linux ARM64, browser Wasm and WASI. All 36 outputs matched their expected bytes under Wine 8, QEMU user 7.2.22, Chromium 159 and Node 22.23.5 with WASI Preview 1. The ARM64 compile used an explicit cross sysroot.

The local pre-commit hook ran the full Jenkins recipe through `bash internal.sh` on base `c500e6a8eaa2db0d288e00161f9f24f79655f729`, tree `f8920c3f973cef2f912fcb20b6c67f0df194ac7e`. Elapsed time was **13m 01.225s**, with zero queue wait. Node passed 533 tests and Playwright passed 215, with two configured skips in each. All 238 site assets matched. Pre-push reused the receipt for that base and tree.

Jenkins canceled queue item 2448 for the exact commit before allocating an executor. Item 2452 led to Tower build **#480** on descendant `a139da0ed201003ded82a67b1c7cc7c19683b41f`. Jenkins reported **SUCCESS**, and the live Pages receipt names that descendant and site archive SHA-256 `c6abc45bc296914537d5448bb8a47dad39c88f4869c25287a64c047c8525004a`. From queue entry to pipeline start was 8m 57.497s. The pipeline reported 21m 33.644s including an internal wait for the executor. The archive does not establish the time from executor allocation through artifact verification. It records the whole-job duration, queue observations and stage checkpoints separately.

## Open work in priority order

1. **Linux x64 distribution and successor build.** The default development archive still relies on installed LLVM and Clang. The package-only verifier failed at link with `Cannot find tool: clang`, and the minimal guest exited 127 at startup without system LLVM. The opt-in Debian 12 package passed the ordinary-program checks above. Exercise its installer in a fresh unprivileged environment and record a complete successor compiler build with explicit build inputs. The development installer, ordinary-program package and full compiler build each have different prerequisites. Use `docs/platform-target-matrix.md` and `docs/bootstrap-distribution.md` at the published commit for the recipe and the established coverage.
2. **Windows x64 distribution.** Commit `337b1b28f31a095f29cbdc0b5847212c0fb8716c` records a real Windows Server 2022 kernel under QEMU. An ordinary user verified all 151 installed files, interpreted all nine examples, built and ran their native PEs, and ran nine Linux-produced PEs. All 34 companion tests passed. Jenkins #475 succeeded on the exact commit, and the live Pages receipt matched its archive. Package that kit reproducibly, exercise a fresh ordinary-user install and build its successor. The bootstrap packager assumes a Linux x64 archive root. The documented Server 2025 reference and physical Windows hardware still lack run evidence. For the guest verifier, link its COFF object with the compiler memory library and MSVC `mainCRTStartup`. The archive contains the working Tower guest runners and import manifests.
3. **Native macOS and the remaining target matrix.** Both Mach-O architectures have compatibility-runner evidence under Darling. Native Intel and Apple silicon compiler installation, execution and Cocoa examples are **not run**. The retiring host was Linux x64 and had no native macOS runtime. Keep native ARM64 hardware distinct from QEMU user runs. For suites beyond the nine CLI examples and the named companions, use the per-run rows and oracles in the repository matrix before promoting a cell. Separate browser, WASI and GPU fixture requirements are documented there.

## Branches and evidence

| Branch in `TrevorSundberg/tower` | Contents |
| --- | --- |
| `main` | Published Linux compiler and Windows execution changes above. Earlier merged work includes WASI Preview 1 CLI output at `b1e14199d`, relocated Clang lookup at `76657819d`, example matrix checks at `dac3aa4c5` and ARM64 Darling examples at `787d00038`. |
| [archive/platforms/evidence](https://github.com/TrevorSundberg/tower/tree/archive/platforms/evidence/evidence/platforms) | Portable evidence under `evidence/platforms/`. The checksum inventory is `CONTENTS.sha256`. The Debian directory holds the exact package, payload manifest, tool versions, gate checkpoints, guest logs, compiled cross-target binaries, expected and observed output, and CI receipts. Windows Server contains the guest runners, kit hashes, companion and example results, PE imports, timings and #475 receipts. Darling, WASI and example-matrix directories hold earlier fixture and execution records. |
| [archive/platforms/source-history](https://github.com/TrevorSundberg/tower/blob/archive/platforms/source-history/journals/platforms-source-history.tsv) | Unpublished source history and qualification candidates, including the earlier WASI branch, local measurement refs and recovered stashes. The TSV maps original names or receipts to commit IDs. Each listed commit is reachable from the archive tip. Use `git show <sha>` to inspect one. These are historical snapshots. |
| `archive/platforms/journal` | This handoff in `journals/platforms.md`. |

To recover the exact Debian compiler archive, use the evidence branch. From `evidence/platforms/debian12/package/` run the following. The resulting archive is 101,004,034 bytes with SHA-256 `bf0caffbf693cf28dc23e3340d99422aafa589cba272fb2026ccb623e503a72a`.

```sh
cat tower-linux-x64-debian12-a4b30d201.tar.gz.part-* > tower-linux-x64-debian12-a4b30d201.tar.gz
sha256sum -c tower-linux-x64-debian12-a4b30d201.tar.gz.sha256
```

The 36 guest-built cross-target programs are in `debian12/cross/exports.tar.gz`, SHA-256 `0a79eab5852e59e81348b9e452a4849c2519ebd49112e4ffd54008f8f42666a4`. The Windows guest media can be identified by `windows-server/guest/media.sha256`. Obtain the OS image and vendor SDKs from their distributors.
