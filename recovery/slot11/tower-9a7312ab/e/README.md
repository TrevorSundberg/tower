# Quadro native Tower counted draw, assignment 9a7312ab-4069-446d-893c-9f76a778dc66

The source.bundle prerequisite is 2bf097e076107ad57d04cb307462fa45258132a6.
The review tip is in review.commit. commits.txt identifies the integration,
the later two-record differential and the replay note. The rendering-scoped
inputs and Tower main are in final-refs.txt. The worker used the registered
Tower SSH reader. The shared project checkout stayed at its initial commit.

## Native replay

On slot 11 with its NVIDIA ICD installed, run `bash replay-packet.sh` from
this archive. It verifies SHA256SUMS, extracts the five runtime packages into
private storage and compares complete stdout and the independent Tower oracle.
Each executable directory contains the same three validated SPIR-V assets.

```bash
./counted_fixture draw14 shaders/produce.comp.spv shaders/triangle.vert.spv shaders/color.frag.spv
./readback_fixture 0
./counted_fixture counted-core13 shaders/produce.comp.spv shaders/triangle.vert.spv shaders/color.frag.spv
./counted_fixture draw14 shaders/produce.comp.spv shaders/triangle.vert.spv shaders/color.frag.spv pair
```

Each command selected Quadro RTX 6000, Vulkan 1.4.351, NVIDIA 615.71.10,
UUID 26f60f6cead65faf0253a959b2e93a2d, index/family/queue 0/0/0, loader
and Khronos layer 1.4.313. Each submitted once, signaled one fence, used
coherent staging and finished with zero validation warnings/errors. The
counted commands used the original independent 438/273/95-word fixture
shaders. Draw's reported 292/285/84-word assets are separate. The exact
Draw hashes and corrected Draw pixel receipt were unavailable in the
assigned Tower refs. No claim about Draw's on-device pixels follows here.

before.log, strict.log, replay.log and
core13.log have two count+record/caller samples. The original 112 bytes
have SHA-256 a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6.
Each 32-byte caller has offset 4, span 24 and pitch 12. Counts zero and
one returned four 112233ff and four 4080bfff texels. clear.log includes
the independent CPU refusals and 24-byte shaderless clear. The pair
capture has two 44-byte prefixes and two guarded 32-byte callers. Each
prefix contains (3,1,0,0,0) and (3,1,3,0,0), covering all six uint16
index elements in two disjoint ranges. Compute supplies record zero.
Transfer supplies record one and final count. Additive blending gives
51a2f2ff at count one and 91ffffff at two, four pixels each. The 152
bytes hash to 985872ef06325cdd21b0e0151690f8c9dd262cbdaee999ee48df0d3502bd9a6e.
clamp.log changes maxDrawCount to one at the actual returned Vulkan function
address. The count word still reads two and the image reverts to one draw.
The experiment covers two consumed commands.

## Source rebuild

Verify the archive manifest. In a clean private checkout, fetch the queue
review through the authorized Tower reader, check out the exact prerequisite
on local main, run `git bundle verify /path/to/source.bundle`,
`git fetch /path/to/source.bundle HEAD`, then `git merge --ff-only FETCH_HEAD`.
Run `sha256sum -c /path/to/source.sha256` from that checkout.
For the worker's build layout, choose a private root D, place the checkout
at D/src and copy this evidence directory to D/e. Run the following from
D with that D exported. setup-sdk.sh restores the checksummed Debian compiler
dependencies and the previously working Vulkan packages into D/sdk and D/vk14.

```bash
bash e/setup-sdk.sh
bash e/build.sh
bash e/expected.sh
bash e/controls.sh
bash e/pair-check.sh
bash e/oracle.sh
```

Controls and measurements write logs into D/e. Work on a copy of the packet.
The exact original source pathname was /tmp/tower-9a7312ab/src. Tower includes
that path in a local symbol. A fresh checkout at a different absolute path
matched stripped ELFs and the four full logs. At the original pathname the
independent rebuild reproduced both unstripped ELFs, the counted object and
the three SPIR-V files. clean/ and different-path/ retain the build comparison
and captures. source.sha256 lists the modified sources. fixture-source.sha256
and build-inputs.sha256 identify the fixture closure and compiler inputs.
baseline/ is the checksummed runner from the previous hardware gate packet.
integration/ is the first local commit. review/ is the post-differential build.

## Checks and measurements

trace.log traces the ordinary unoptimized entry through both gate predicates,
shader creation, indirect recording, queue completion and the destination
loan. integration-dispatch.log and dispatch.log trace the optimized programs
through the returned draw procedure and the two Tower library functions.
controls.log records argv, expected exits, raw comparisons, the legacy loader
strict refusal, shader ownership controls, missing and wrong assets, all
gate/layout tests and the real llvmpipe allocation refusal. The terminal
queue control intentionally aborts. failures.log covers six additional
injected failures in the two ordinary GPU callers. The six child exits are
1, 1 and 134 for each program. The archive preserves the early comparison
and compile failures. pair-first.log has correct pixels but exit 1 because
the original 32-byte formatter could not print the entire 44-byte prefix.

integration-time.tsv and pair-time.tsv give separate fresh runtime and warm
compiler measurements, three samples each. Columns are revision, operation,
jobs, sample, wall/user/system seconds and peak RSS KiB. draw-time.tsv compares
the same final binary's 0/1 and 1/2 controls. host.log records the CPU and
affinity. The measurements include device and validation startup. address.log,
thread.log and pair-san/ contain the integrated and pair sanitizer attempts,
link maps and instrumented disassemblies. Both ASan+LSan hardware runs exited
0. Both TSan processes failed startup with the denied personality call (139).
Tower source-level UBSan, real device loss and noncoherent hardware were
unverified. The original host 12 two-live-queue experiment remains separate.
