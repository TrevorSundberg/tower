# Win64 ordinal 11 on Quadro RTX 6000

Job `7c91ce1f-c91a-47a6-a118-78c62e288f79`, slot 11. The source bundle
applies to frozen control 7f1d8263. HEAD and the job-named ref resolve to
the revision in revision.txt. baseline.tar.gz is the original control
packet including its prerequisite bundle, consumer COFF, SDK comparator,
ten-entry DLL, reference capture and the contract-only expected.lib. The
older clients and eight provider COFFs in legacy/ come from the verified
ordinal-ten handoff and its archived ordinal-nine control.

From a fresh extraction, run on the prepared Linux NVIDIA host with its
reader, the matching SDK in packages.txt and a fresh output directory.

```bash
sha256sum --quiet -c SHA256SUMS
D=$(mktemp -d)/run PREPARED_SDK=/tmp/finish-cce07bd9/sdk \
TOWER_READER=git@kinmen-9a6f54f775076522-reader:TrevorSundberg/tower.git \
bash ./replay.sh
```

The script verifies the original SDK capture before rebuilding, and the
release hashes after all checks. scripts/build.sh gives the full external C
link against the actual release tower_graphics.lib. scripts/check.sh runs
the Win64 recording and device checks, the deliberately clobbering first
source failure, and three interleaved timing pairs. scripts/compat.sh runs
the frozen clients with the new DLL. scripts/native.sh builds and inspects
the sanitizer executables. The SDK reference has its own image creation path.
All phases use the original consumer and fixture inputs or check compiled
objects against their frozen counterparts.

products/ contains the two intact published files, both provider objects,
the Win64 DLL and import library, the external capture executable, both
recording links, maps and the compressed full linked-device capture.
products.sha256 pins deterministic files relative to a replay's e/bin.
In the checkout, the release manifest is in graphics_dll_windows.md and
the Quadro receipt is in docs/temporal-opcode-research-journal.md under
“Win64 image creation through ordinal 11”. host.txt identifies the CPU,
quota, software, compiler, validation layer and device.

results/original/ contains exact expanded compiler and linker commands,
PE tables, Wine loader traces, Vulkan calls, raw application output, exits
and elapsed/user/system seconds and peak process RSS in KiB. The independent
capture verifier reads the complete stream. The image_lifetime Tower verifier
checks the order and handles of requirements, allocation, binding, views,
submit/wait and cleanup. The deliberate deletion of an allocation event
was rejected. Validation covered the synthetic external C application on
Linux/Wine and physical Quadro hardware. Native Windows and the shipping
Draw client remain open.

A clean fetch and bundle replay passed control, build, verifier, hardware,
legacy and native sanitizer phases and reproduced all 15 pinned products.
results/clean.log and results/clean/ retain the independent run.
