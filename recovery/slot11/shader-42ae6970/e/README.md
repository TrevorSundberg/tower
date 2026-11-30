# Host 11 rendering shader handoff

Assignment 42ae6970-2620-44fd-9992-d51e26155a4d. Implementation
`55dbda860591188a7f01e01791ec2b95e3aa4cb6` is on isolated local main.
The bounded bundle uses public rendering base
`d779b775ddf6434b976e6214670507446a707f13`. This includes the shader-module
and counted validation helpers over public Tower main
`a580e70af42e67d5309c4121737fa9e21652a9dd`.
The bundle SHA-256 is
`508c640488d6f1b35a5c76e9f6e5c1e3f6ac1a55619e8b11760ffbb9b30fc2fb`.
The manager owns review and publication. All GPU evidence originates on the
existing Quadro RTX 6000 in host 11. Vulkaninfo, device selection, checksums,
prior package seal and compiler/runtime provenance are in this directory.

## Restore and replay on the reserved host

Extract the packet in an empty directory. Use the public Git remote already
authorized for Tower. The following creates a standalone checkout on local
main without modifying an existing branch elsewhere. All output goes inside
that directory. The example uses the installed SDK paths recorded in env.sh.

```bash
set -euo pipefail
export D="$PWD"
(cd e && sha256sum --check --status SHA256SUMS)
git init -b main src
git -C src remote add origin https://github.com/TrevorSundberg/tower
git -C src remote set-url --push origin disabled://read-only
git -C src fetch origin refs/heads/rendering/vulkan-shader-module-39e33fd4
git -C src bundle verify "$D/e/source.bundle"
git -C src fetch "$D/e/source.bundle" refs/heads/main
git -C src checkout -B main FETCH_HEAD
test "$(git -C src rev-parse HEAD)" = a1476cd1127f5b7e8a49f29274badb8cc85d73e0
bash e/rebuild.sh
bash e/check.sh
bash e/entry-check.sh
```

The replay scripts write new evidence in e/. Preserve the original archive.
The packaged implementation, CPU and device executables are in bin/.
Likewise contract.md and journal.md mirror the implementation's documentation.

## Observed checks and raw evidence

- `mix`, `edited` and `twice` each have a checked `.foundation` file,
  single-worker assembly, four-worker comparison, `.spv`, `.dis`,
  native `.cpu`, literal/CPU `.expected.bin`, device `.readback.bin`,
  and a complete `.gpu` transcript. The raw readback bytes are decoded from
  the driver's actual mapped-buffer hex line. Each matched the separately
  compiled native output, and the native output matched the explicit
  independent literal in check.sh. The negative oracle run rejected the
  original shader paired with the second entry's output; the wrong digest
  failed before submission.
- `*.1.err` and `*.4.err` are entry rejection diagnostics with zero-byte
  stdout files. The edit changes both a literal and an opcode. The four
  repeat logs per case cover independent device creation, submit and teardown.
- `rgba.log` and `counted.log` are actual pixel, command and validation
  results on host 11. `rgba-fixtures.sha256` matches Tower `3dd5f11f`.
  Draw revision `36f61b4b312e41846742985bab4884f99f2c62ed` is the upstream
  oracle attribution from the existing published contract. No Draw build or
  other backend was run for this compute result.
- `profile.tsv` records wall, user, system, peak RSS, major/minor faults
  and context switches. `*.heap` contains glibc allocation samples.
  `counted-*-*.time` and corresponding logs compare the shared counted
  helper before and after with verified pixels. Build measurements include
  the complete standalone compilation and individual compiler units.
- `maps/`, `linked-runtime.txt`, sanitizer IR extracts, stderr, stdout and
  exit records identify actual coverage. The compiler passed ASan/LSan at
  width four and TSan on retry 14. `sanitize.sh` exits nonzero because the
  GPU leak-enabled and thread-instrumented runs did not both pass. The GPU
  address-only result and its separate leak-enabled failure are recorded.
  In `loader.720894` the validation layer maps at 0x78419429f000 with size
  0x1560c30. All eight allocation callers from leak-replay.stderr lie within
  that range. Total leakage is 3,584 bytes. On an initialized GPU TSan replay
  the faulting PC 0x7f18c75bd7cb maps to libclang_rt.tsan-x86_64.so at
  0x7f18c74e8000 in device-trace-3-loader.721469. GPU race coverage remains
  incomplete. The GPU driver itself is external and uninstrumented.
- `replay-bundle.log`, `replay-build.log` and `replay-check.log` record the
  independent clean recovery and test results. Earlier diagnostic build/link
  trials are retained alongside the final commands.

The next compiler integration needs ownership of the CLI option for the
Vulkan target plus export selector, packaging for the assembler or binary
writer, and tests that the driver's checked program reaches this emitter
before optimization/normalization. The present handoff is a working
standalone renderer-side pilot for the pinned single-buffer integer ABI.

The final local review tip is `a1476cd1127f5b7e8a49f29274badb8cc85d73e0`. The second commit records the clean
replay. The code, tests and bootstrap are identical to the implementation
commit. The implementation-only bundle used by the independent rebuild is
also included. The two clean compiler executables match after stripping local
symbols, whose generic names include the absolute checkout path. The prior
shared clone's historical missing-blob log is retained in git-connectivity.log.
Fresh public-prerequisite connectivity passed in final-bundle.log.
