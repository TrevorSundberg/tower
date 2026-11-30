# Integrated Win64 command qualification on slot 11

The current control and the current candidate both use the shared
readback_completion.tower published in b1db999ae7b5d77e9ec261a1f5d0b6f822db6b4b.
The full initial receipt, with the separate c74de3f0 controls, binaries and
bounded bundle, is preserved byte for byte in c74de3f0/. The top-level
review.bundle applies to b1db999a. HEAD is the tested tip.

| Linked executable | Two-import control SHA-256 | Five-import candidate SHA-256 |
| --- | --- | --- |
| Ordinary counted.exe | a608856324e0ed0111c2931a0b2eff81d37c6976dcb117646c878c0c86a3f205 | 0351d864f12acb21d1130103f3745359331df67c4ab8d611a39c40730a953881 |
| MinGW CRT caller.exe | 90cf0311d8573e350102e92d1e0c3b271b929ad28d4dbb2ba9301e48a83eb369 | e390a1d8903e9b145f47ba9545ce3801384d6d65c710d4aea78d070d0e880296 |

The two-import binaries are bin/before-ordinary.exe and bin/before-crt.exe.
The five-import binaries retain their normal names. Each uses the 16-entry
tower_graphics.dll (8fc64f24fd5491d129494dc6645be46680b87067e2288ac45f3614f242096ed7).
Both used the same import library (2d56f882882f90a67ae8a063899841b0968dc6d35476967eaf1fa53b5d0d945c).
products/ contains the PE tables, link maps and source depfiles.
deps/ and fixtures/ contain checked inputs. The release outputs and all
three shaders reproduced byte for byte. The source edits only select
command_submission.tower in place of the three local implementations.

## Execution

Wine 8.0, slot 11 Quadro RTX 6000, NVIDIA 615.71.10, Vulkan 1.4.351,
device 0, UUID 26f60f6cead65faf0253a959b2e93a2d, queue family/index 0/0.
Host libvulkan.so.1.3.239 inserted Khronos synchronization validation.
loaded.sha256 and logs/*-load.err identify the adjacent graphics DLL, guest
system32 vulkan-1.dll and winevulkan.dll, host loader, layer and ICD.
Host driver memory was coherent. All four PEs exited 0, waited for the
real fence before mapping, had zero validation warnings/errors and matched
the independent 112-byte oracle
a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6.

One example with paths relative to the build directory is

```bash
VK_LOADER_DEBUG=layer VK_LOADER_LAYERS_ENABLE=VK_LAYER_KHRONOS_validation \
VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT \
wine64 ./counted.exe counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv --external-layer
```

Use caller.exe for CRT. logs/*.argv record actual invocations. The two
control PEs entered their own begin, end and submit routines. Both
candidates entered the mapped graphics DLL at RVAs 11a0/1200/11f0.
Real reset and one-time begin used the allocated primary. The submit
descriptor pointed to the same command-buffer slot supplied to end.
Each queue submit borrowed that descriptor, the selected queue, and the
new unsignaled fence. Both draw callbacks on all four PEs used the PFN
obtained on the selected device. Shader creation and destruction were
observed on that device. The clamp, failed fragment creation and
malformed shader/argv controls used the original scripts.

Each of the four programs ran all five modes. normalized.log records
twenty outcomes. logs/*-cmd-*.out/.err/.argv/.exit are the raw
debugger stdout, loader trace, actual debugger and guest argv, and
inferior status. normalized/ contains signed diagnostics, the complete
loader sequence starting at fence creation, individual bound and freed
memory handles, and successful captures. Controls and candidates matched
event order and results in every case.

| Observed/injected operation | Diagnostics | Wine status | Readback and ownership |
| --- | --- | ---: | --- |
| Real submit and wait | none | 0 | Mapped after wait, freed four |
| Real submit, injected wait −1, real same-queue drain | −1 | 1 | No map, freed four after successful drain |
| Injected submit −2 | −2 | 1 | No wait/drain/map, freed four |
| Real submit, injected wait −1 and drain −2 | −1 then −2 | 3 | No guest map, destroy or free after submit |
| Injected submit −4 and drain −2 | −4 then −2 | 3 | No guest map, destroy or free after submit attempt |

The negative values were supplied at guest loader entry by the debugger.
The real driver operations in these traces completed successfully.
The two terminal cases flushed both operation names, signed diagnostics
and the retirement message before exit.

## Reproduction

Verify SHA256SUMS in the extracted packet. To use Git, run
`git bundle verify /path/to/review.bundle` and
`git fetch /path/to/review.bundle HEAD` from a repository containing
b1db999a. For a Git-free offline build from the packet, use LLVM 19.1.7
(including lld-link, ld.lld, clang, llc, opt, llvm-readobj and llvm-dlltool),
glslangValidator 12.0.0 and spirv-val 2023.1. Put those host executables on
PATH and expose the shared libraries required by the packaged Linux x64
Tower compiler. The target libraries and compiler/resources are included.

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
packet=$PWD
w=$(mktemp -d)
mkdir "$w/src"
tar xzf fixtures/sdk-source.tar.gz -C "$w/src"
export MINGW_SYSROOT="$packet/inputs/mingw" MINGW_GCC_LIB="$packet/inputs/gcc"
bash scripts/replay.sh "$w/src" "$w/build"
```

The build produces ordinary and CRT PEs in each arm and verifies the
products against the actual hashes above. For the full device replay
on this worker, the following runs its builds with socket and connect
denied and uses a new Wine prefix and Xvfb session.

```bash
export PREPARED_SDK=/tmp/finish-cce07bd9/sdk
export EXTRA_TOOLS=/tmp/win64-4c63ff5e/tools
bash scripts/replay-device.sh "$(mktemp -d)/qualification"
```

Package manifests with versions and checksums, the loader definition and
import library are in fixtures/. build.sh in the SDK and logs/*build.log
give exact compiler and linker commands. The manager's expected hashes
are in fixtures/manager-control.sha256.

## Costs and coverage

costs.txt contains eight warmed process samples per arm and executable,
summarized by median wall time, median CPU and maximum RSS, plus three
warm fresh-output builds and one/four-worker isolated object comparisons.
Raw time receipts and per-run output are under logs/. The dual E5-2699 v4
worker had 88 logical CPUs and a 10.56 CPU cgroup quota. Full builds used
one Tower worker. Runs used one application at a time with the same
working directory and filename, a warm Wine server and alternating arm
order. Complete build wall medians were 8.550 s control and 8.910 s
candidate. Ordinary process medians were 0.415 and 0.355 s. CRT medians
were 0.470 and 0.360 s. These are whole-process measurements.

The merged-source native Linux ASan/LSan runs passed the image check
with and without validation. With validation off, both exited 0. With
validation on, both reported 4,023 bytes in twelve allocations, including
validation-layer stacks. Both TSan processes faulted on a secondary
thread (66); separate launches failed before main at the ASLR personality
check (139). Full application instrumentation on Win64 and physical
Windows execution remain open. The trapping-UBSan C recorder evidence for
the identical DLL is retained inside the original packet. The current
packet contains fresh native IR extracts and link maps in native/.

The packaged Git-free source and static inputs reproduced all four PE hashes in a fresh work directory. A fresh Wine prefix repeated all twenty traced processes and the complete normalized event, diagnostic and successful capture comparisons. replay-receipt/ contains the second receipt.
