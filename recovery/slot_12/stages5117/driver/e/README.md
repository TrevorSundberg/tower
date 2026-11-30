# Linux towerc Vulkan 1.1 integration on rendering slot 11

Assignment cd4b3472-0da1-49ac-96c5-d609c1f4250f passed the normal-driver and
device acceptance check. The public main prerequisite is
a580e70af42e67d5309c4121737fa9e21652a9dd. Local compiler source is
c32779f9078518fde716ba2ab2c7c877f2f997db. Review tip
5a4a9eb2b97c62816c94e140c93f219e867f377d adds the measurements to the
project journal. The Git input has two commits. Public driver naming and
publication belong to the compiler manager.

```sh
towerc transforms.tower --target vulkan1.1 --entry mix_word -o mix.spv
towerc transforms.tower --library -o transforms.o
```

The same installed development binary ran both commands. Its SHA-256 is
e086b22978f0819c6655ba18612bcf624e4665d9c1e8c1245d4d86be220d2e5c.
The 59 compiler resource files are in dev/share with their hashes in dev.sha256.
SPIRV-Tools Debian amd64 2023.1-2 supplies spirv-as and spirv-val on PATH.
The binary calls them with explicit argv. mkstemp reserves siblings and a
successful rename publishes validated output. Failure preserves the old
shader. Both tools' nonzero statuses propagate through the Linux driver.

## What to review

- source.bundle replays on public main. bundle-replay.log records the clean
  fetch, verification and compile comparison. driver-guide.md contains the
  in-tree supported build and smoke-test commands. reproduce.md also describes
  package-only replay. journal.md is the recorded result.
- The reviewed emitter blob is unchanged, installed in scaffolding/backend
  so the existing compiler-project source walker includes it. The normal
  driver compiles one checked program and bypasses LLVM normalization for
  this shader target. The shared CLI touchpoints are driver_options,
  driver_types, driver_prepare, driver_services and driver_compile. POSIX
  staging and Linux process status are the host transport changes. The
  ordinary run API retains its zero/one behavior. The public bootstrap
  and target runtime packages have no source diff.
- accept.log records each native compile and link, byte-for-byte comparison
  against the published driver's CPU/Wasm objects, validation, disassembly,
  dispatch, and all 24 native/readback word comparisons. The three SPIR-V
  binaries and GPU bytes exactly match the sealed producer. mix.gpu,
  edited.gpu and twice.gpu identify the physical NVIDIA Quadro RTX 6000,
  driver 615.71.10, signaled fences and zero Khronos validation warnings/errors.
  The .cpu and .readback members contain eight words apiece. artifacts.sha256
  and instruction-changes.txt identify the exact products and operations.
- invalidate.log exercises a Ninja build around an imported function, changes
  its module source and checks the new binary and clean following invocation.
  reject.log covers negative selectors, division, signatures, conditional
  rejection, tool failures, prior output and cleanup. stress.log covers
  competing publications. check_driver is the small ordinary Tower regression
  built from the included source revision. The existing CLI option policy
  fixture also passed.
- CPU strict float and optimized/unoptimized output passed. Compiler main
  exposes no permissive float switch. A separate permissive compiler
  revision and its run remain unverified. No new shader float or division
  behavior was admitted.
- profile-pilot.tsv and profile-after.tsv contain two samples per size/worker
  count, affinity 4–7, with both external tools and checked outputs. Columns
  are source, workers, sample, wall seconds, user seconds, system seconds,
  peak RSS KiB, minor faults, voluntary and involuntary switches. The larger
  imported case requires the checkout grammar root. profile-native.tsv
  compares native object emission by the published and new drivers.
  profile-before.tsv is the preliminary pre-change run without a validator
  in the timed region. The .heap files contain the child and compiler glibc
  reports. The memory samples attribute most of the RSS difference to
  the shared LLVM mapping. These measurements cover compiler latency.
- check-address.log and check-thread.log record the full sanitizer builds'
  normal CLI runs, accepted and rejected, at workers one and four. Inspect
  both maps, altered-function instrumentation, object tables, and per-attempt
  stderr/status. All four cases completed in each mode. TSan also had 23
  personality() startup failures. The external tools, GPU provider, driver
  and LLVM were outside compiler sanitizer coverage. No Tower UBSan mode
  was available. The earlier pilot's GPU leak and TSan limitations remain
  documented in the producer packet.
- host.txt, compiler-identity.txt, sources.txt and pilot-input-manifest.json
  record host and source provenance. The producer device executable was reused
  from the verified sealed archive. rgba.gpu is a separate new RGBA8 control.
  The checksummed fixture sources are at rendering revision 3dd5f11f over
  the named compiler main, with Draw oracle attribution 36f61b4b.
