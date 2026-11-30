# Counted indexed draw from ordinary Tower

Host 11, assignment `c18b38a8-bfcc-49c4-b7c8-2581d3eb1a70`. Import
`library.graphics.vulkan.counted_draw` and call
`tower_vk_record_indexed_indirect_count_v1`. This packet supplies the incremental
`counted-draw-c18b38a8.bundle` on `b52de45a4360db19dc6c8dad91e9f1e66d0ff028`.
The tip is `995f13df969b1398c75826753729f8e04dd8f992`. The public application
recipe is at the end of `scaffolding/library/graphics/vulkan/counted_draw.md`.
The journal section “Public Tower import for counted indexed drawing” records
layout, results, measurements and limits. The shared main checkout retains its
preexisting local commit. All source work used a private detached clone.

## Review and replay

Run inside the extracted e directory. The public module and example can be built
with the packaged compiler and LLVM 19 on x86-64 Linux. The qualification below
uses the prepared slot 11 Linux SDK, Wine/MinGW and NVIDIA ICD. The authorized
reader needs the base, Wine fixture ea6ce027 and original CPU controls 3dd5f11f.
The replay script creates a new local directory and prints its path. Supply an
absolute path for each input. On another prepared Debian host, use the package
versions and digests in scripts/packages-sdk.txt to reproduce the SDK root.
The private tool extraction below provides the additional GNU ld/GDB packages.

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
export READER=/home/agent/projects/tower
export PREPARED_SDK=/tmp/finish-cce07bd9/sdk
export EXTRA_TOOLS=$(mktemp -d)
bash scripts/prepare_tools.sh
bash scripts/replay.sh
```

To inspect the source alone in an existing *private* checkout with the base
available, run `git bundle verify /path/to/counted-draw-c18b38a8.bundle`,
fetch its `refs/tags/counted-draw-c18b38a8`, then inspect
`git diff b52de45a FETCH_HEAD`. The bundle contains one local commit. Its four
paths are the import, the external example, the public recipe and the journal.

## Evidence

* `logs/host.txt`, `fixture-inputs.sha256`, `fixture-build.log` and
  `cpu.log` identify the host, compiler, fixture inputs and CPU reference.
  The latter three files are in logs/. The supplied fixture objects rebuilt
  byte-identically from ea6ce027 with the prior ABI hook. The timed version
  adds QPC around that hook. The reproducible COFF relocation rename selects
  record_counted for all three arms. The device-owning fixture uses Vulkan
  loader imports. The external application object has a single public
  graphics import and no Vulkan loader or provider source in its depfile.
* `logs/combined-session.log`, `*.d`, `*.nm`, `combined-exe-*.map`,
  `combined-exe-pe.imports`, `combined-exe-linux.elf` and `names.actual`
  cover both ordinary application executables and the shipped exports.
  `fixtures/release.sha256` gives the three published product digests.
  `logs/wrong-*.out` contains the expected signature error on both targets.
* `fixtures/expected-matrix.log` is the earlier 38-row SDK receipt.
  The direct C arm uses the unmodified base C regression. The typed arm
  rebinds its single application call at compilation to the imported Tower
  forwarder. The guard arm uses a Tower callback, translates opaque recording
  handles and checks both buffer words, recorder state, sentinels, returned
  status and every forwarded argument before returning to the C harness.
  Rejected cases never enter the Vulkan driver. All nine Linux/Win64/Win64 C
  UBSan receipts match the 38 expected rows. `logs/linux-provider.txt` shows
  the ELF dynamic binding.
* `c_raw`, `c_provider` and `typed` identify the three GPU arms. The raw C
  reference is a C SDK call through the supplied device PFN for the two
  valid fixture draws. The C provider reference uses the previous C bridge.
  Each fixture reuses the same primary, GPU stream, shaders and readback
  code. The C provider and ordinary Tower objects each emit a five-byte
  forwarder, and the resulting normal and timed PE pairs match exactly.
  `bin/` has separate binaries. Their individual maps identify which object
  the linker consumed.
* Each normal arm exited 0. All returned captures match the 112-byte reference,
  including both counts, complete records, all pixels and both guarded caller
  buffers. `logs/selection.log` records the loaded DLLs, application lookup,
  host layer, queue/fence and map. `logs/dispatch-0.out` verifies the lookup
  return, named Wine module export, two provider entries, seven PFN arguments
  in order and two returns of 1. `logs/dispatch-1.out` records a deliberate
  maximum of zero after entry. The GPU's count stays 1, the second image stays
  clear and the original raster oracle exits 1. `fixtures/clamp.raw` is the
  separately assembled expected capture for this intervention.
* `logs/statistics.txt` gives the three-arm and compile medians. Raw QPC,
  process wall/user/system seconds, peak KiB, argv, stdout, stderr, status
  and binary captures are in logs/. Same Quadro RTX 6000, NVIDIA 615.71.10,
  Vulkan 1.4.351 device, Wine 8.0 counted-core13, host validation 1.3.239,
  one recording thread, one queue. Five interleaved warm processes per arm.
  Hardware timing followed successful byte checks on all three arms.
* `logs/sanitizer-suite.log` and its disassemblies, maps and exit files cover
  Linux ASan/LSan and TSan on the Tower code, with trapping UB checks on the
  C recorder. The four-thread pthread control uses separate stack-owned
  recorder states. `concurrent-tsan.elf` in logs records dynamic runtime
  and libc dependencies. PE C trapping UBSan passed. On this cross toolchain
  the PE ASan import runtime is absent and TSan is unsupported for the target.
  The GPU/driver execution used the release DLL.
* The retained development failures include a relative script path after chdir,
  a diagnostic text mismatch, a missing callback trap runtime at guard link,
  and combined-executable CRT/checked-conversion link probes. The first clean
  replay attempted to launch the combined PE before placing its DLL beside it.
  The corrected recipe copies it first. An initial trace filter also counted
  X11 host-driver lookups. The application lookup uses Wine's exact
  `trace:vulkan:vkGetDeviceProcAddr` event and its return is checked in GDB.
  Wine emitted USB service diagnostics. The independent Vulkan captures,
  device layer and warning/error callback counts are retained.

The layout inventory is credited to Draw be2fb420, with the earlier GPU-check
contract at Draw 7be8d020. All GPU results here are Tower rendering fixtures
using checked-in control shaders. Draw production execution, physical Windows
and running the full 16384-record capacity remain separate qualifications.

The final clean replay from the named bundle finished with exit 0.
`logs/clean-replay.log` records its command transcript and `replay-logs/`
holds the second set of process exits, captures, maps and sanitizer reports.
The release products, both application objects, both combined executables and
all three normal GPU executables were byte-identical to the first build.
