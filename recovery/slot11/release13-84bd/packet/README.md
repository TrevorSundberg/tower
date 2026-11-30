# Host 11 Win64 allocation release

Assignment 84bd5154-65b1-4ee8-bc56-c709b6a487a8. Three local commits on the
combined recorder at a2b0899a. The revision file identifies the reviewed tip.
The packet is a local handoff for rendering. The source bundle advertises
both HEAD and refs/heads/rendering/win64-image-allocation-84bd5154. Either
ref can be fetched into an authorized Tower clone containing the base.

## Clean reproduction

Extract the packet. From its directory on the reserved host with the prepared
SDK, run the following. The script verifies the manifest, creates a new checkout,
checks the named ref, runs the recording and GPU checks in a private Wine prefix
and display, and prints the results directory.

```bash
TOWER_CHECKOUT=/home/agent/projects/tower PREPARED_SDK=/tmp/finish-cce07bd9/sdk bash replay.sh
```

For just the release DLL and the ten-case recorder in a configured Win64
LLVM 19/MinGW/Wine environment, run from the fetched checkout root.

```bash
out=$(mktemp -d)
v=scaffolding/library/graphics/vulkan
"$v/build_graphics_dll.sh" "$out/graphics"
"$v/osd_checks/check_allocation.sh" "$out/allocation" --release "$out/graphics"
```

## Raw evidence

- `inputs.git`, `input-blobs`, `base`, `revision`, `commits` and `changes` identify the two releases and local changes. Source and header match both 26efb7bb and 182eaee5. After the work, the portable ref advanced to 552485ac with a Linux adoption documentation change.
- `control/` contains the selected frozen inputs from the verified 5994bd8f packet, including its original allocation observations, before executable, old library pair, capture verifier and encoded raw SDK stream. The frozen caller uses its own SDK selector. No Draw or compiler changes are included.
- `evidence/release/` contains the DLL, import library, linker map, contributing objects and loader definition. `evidence/matrix/` contains the external C COFF and PE, imports, exports, relocations, exit codes, guarded rows and Wine load logs.
- `evidence/hardware/` contains the actual external hardware PEs, link maps, import tables, observed capture and test-only loader definition. The ordinary hardware and UBSan runs use Wine's default Vulkan loader. The observing loader forwards the planner's query through the fixture's trace function to winevulkan. It permits inspection of the driver's actual returned requirements without changing the production DLL.
- `evidence/first/` contains the first raw runs, traces, timers, environment and sanitizer maps. `evidence/clean/` contains the clean replay of the named bundle ref, with commands, exits, native diagnostics, allocations, retirement, timing and pixel checks. The release-12 runtime negative opened the debugger on the first attempt. The clean replay disables it, exits 1, reports the missing planner and emits zero rows. The link negative also exits 1. Win64 reports the unavailable ASan runtime and unsupported TSan target separately.
- `injected-owner.log` records the two failure/accounting checks in the test owner. The real device logs report successful allocations and binds. The checkout covers Wine Win64 and native Linux sanitizer transports. Physical Windows, Win64 sanitizer runtimes and shipping Draw execution are separate checks.
- The production DLL, import library, provider COFF and recording PE matched byte for byte between build roots. The large device fixture embeds an absolute path in its local readback_number symbol. Its build ID and symbol table differ between roots. The hardware PE section comparisons, per-build hashes and actual loader logs are included. Both builds reproduced the same captured bytes.
- `results.md` records the hardware table, mask, index, sizes, guarded digest, fault observations and before/after measurements from the first run. Timing files contain elapsed, user and system seconds, peak RSS in KiB and exit status. Three timed pairs used separate processes on one live Wine server following warm-up. Every timed capture was checked, including the second, clean replay. The device measurement includes the observation forwarder and SDK submission, transfer and readback. It measures the fixture end to end.

The standalone Linux ASan and TSan runs instrument the production Tower function,
not the PE. Disassembly records accesses in the function, and the maps identify
provider, rt.o, four-pthread fixture and Clang sanitizer runtime. The actual
planner needs only stack and caller-provided storage.
