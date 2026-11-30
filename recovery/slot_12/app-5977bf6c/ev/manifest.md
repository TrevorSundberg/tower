# External Linux counted application on slot 12

Assignment `5977bf6c-b21c-478f-a374-f01144317a24`, TrevorSundberg/tower,
rendering SDK `rendering/vulkan-sdk-64d213b2`. The tested local commit is
`2796d696e73cbddeecb6ebe78031cf88dce62d36` (tree
`caf60703304079a5063a6b842c3a96eb6c733256`). The sole bundle prerequisite is
`8b90624980b053cb1ae5070c6f7cc733a3beceb9`. The shared main checkout had an
unrelated edit. Implementation and the final rebase check used a separate
local main. The worker published no refs.

## Reproduce and inspect

Run `sha256sum -c SHA256SUMS` in this extracted archive. In a Tower checkout
containing the prerequisite, verify the bundle with `git bundle verify
/path/to/linux-counted.bundle`, then fetch its HEAD for review. The committed
recipe is in `scaffolding/library/graphics/vulkan/counted_draw.md` under
“Build the external Linux counted application”. Its preceding “Reproduce on
Linux x86-64” recipe builds the separate exported-main raw control. The
application takes no arguments and reads three shader files in its current
directory. For a host with the necessary libraries, validation layer and
ICD installed, the shipped executables can be run from this packet.

```bash
set -euo pipefail
packet=$PWD
cd shaders
export LD_LIBRARY_PATH="$packet/bin${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"$packet/bin/counted_app"
"$packet/bin/raw" counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv
```

`replay/direct.sh` and `replay/raw.sh` contain the exact documented commands
used in the fresh-checkout test, plus a line recording the temporary output
directory. The corresponding `.commands` and `.stdout` files record expanded
commands and output. `commands/replay.sh` fetched the public prerequisite
into an empty repository, verified and applied the bundle, used a separate
copy of the installed host tools/sysroot and ran both guides in a clean
environment. Both executables, the DSO and all SPIR-V files reproduced
byte-for-byte. Both fresh runs reproduced the baseline output. The recipe
only requires the checkout and installed toolchain, loader, layer and ICD.

## Device result

The selected RTX 3090 was physical device 0, hardware, 10de:2204, UUID
cd3d9791fe794e0b3ec29fc16b74d31c, Vulkan 1.3.289, NVIDIA 565.57.01,
family/queue 0/0. Both entries ran the same shared validation, shader hash,
pipeline, recording, submit, fence and readback fixture. The raw executable
calls the Vulkan loader with locally linked command helpers. The application
resolved exactly five SDK entries for shader creation, counted draw, begin,
end and submit. `trace/SDK-bindings.txt`, the two ELF listings and the full
loader logs identify their providers. `provenance/inputs.sha256` includes
the compiler, runtime, ELF, library and shader identities.

| Artifact | SHA-256 |
| --- | --- |
| External counted executable | 9bb575bde089b3e5a0724dc332918ebb8ee547710c02abb2bc397615a5bc0bc5 |
| Raw control | 99d779b9f2f66670756c1936b9724a2087615ab9d65bd45e029de5a383ec6e39 |
| SDK DSO | 2d924e642e1820a8651015802bf56c332215178db373709ee80a5f5d91be76bf |
| Compute | eec373ac834ace1f297927483269bb416255a7437c287a0e87aad32b7e654804 |
| Vertex | 7378f68edf277566a637921c002f755b56ab35fddf66ad20b45020f63e35b999 |
| Fragment | 2960fce4af43a503c2723f9b950890142b95bb561f67e5351941c1f9ad3a7517 |

`logs/{raw,counted_app}.driver` trace the lookup, shader ownership, recording,
fence and map. Both public draws forwarded the resolved per-device PFN and
the seven original device arguments. The primary and shared indirect buffer
matched the preceding GPU copy. Command offset 4, count offset 0, maximum
16384 and stride 20 survived, with both logical sizes 327684. With Khronos
validation enabled the queried PFN entered its layer. All three driver creates
used the same device, null allocator and 438/273/95 words. Each SDK call began
with a null slot and returned called 1, signed 0 and a distinct module. The
three destroys matched the creating device and handles exactly. Queue
submission referenced that primary and the successful fence wait preceded
the coherent map. Validation counted zero warnings/errors after teardown.

Both passes emitted the independent oracle's command (3,1,0,0,0). Count 0
produced four 112233ff texels and count 1 four 4080bfff texels. The debugger
dumped 80 staging bytes and 112 bytes across the four comparison inputs,
including all guards around rows at 4 and 16. Compare `trace/*.bin` and
`oracle/*.bin`. The latter guarded digest a49420a8… is also recorded in the
published shader test. The CPU reference at 3dd5f11f, after base a580e70a,
matched both checked-in oracle sources, and its short pitch, span and source
controls passed. Draw's previously recorded contract reference is
7be8d020b07454789195427588712c72ee465637.

`commands/driver.gdb` suppresses just the second call at the resolved PFN in
the negative run. Both GPU counts and commands and the first image remained
correct, the fence signaled, and the second image contained four clear texels.
The application returned 1. A separate injected driver failure on shader two
returned called 1, signed −2 and an empty output, retired the first module
and stopped before submit. Missing and wrong-digest fragment shaders also
stopped before submit. `draw14` still refused this adapter before logical
device creation. The committed short GDB recipe also reproduced the oracle
failure. An initial incomplete debugger attempt is retained separately.

## Measurements and open checks

EPYC 7282, 32 logical CPUs, quota 15.36, LLVM 19.1.7, one application at a
time, one submitting thread and queue. The published baseline's three warm
runs spanned 0.31–0.34 s wall. After one warm-up, five alternating raw and
SDK samples had medians of 0.31/0.30 s wall and 0.30/0.30 s CPU, with peak
RSS 94924/94828 KiB. Three warm direct builds at one/four workers took
1.24/1.37 s median wall, 1.24/1.54 s CPU and 130152/135496 KiB peak RSS.
The five observed Tower allocations (8,144,1752,1092,380 bytes) were all freed.
Each isolated touch of the SDK, loader, libatomic and runtime IR caused one
executable rebuild and a clean next Ninja build. The object stayed clean.

Application IR with address instrumentation matched the RTX oracle.
Unfiltered leak detection returned 1 with 4023 bytes in 12 allocations on the
instrumented application, the published baseline and both final executables
under the same interposer. Heap stacks include the resident validation layer.
Attribution remains open. TSan stopped at its ASLR personality check, exit
139. Native Tower UBSan, noncoherent readback, device loss, Draw's shipping
Vulkan 1.4 and physical Windows remain outside the completed checks. The
Win64 application is a separate slot 11 assignment. No GPU performance
claim is made from these process timings.

Raw inputs, timing samples, release binaries, debugger dumps, shader files,
sanitizer diagnostics and shell commands are included under the matching
directories. Host-specific paths in the execution transcripts record the
provisioned tools used for the first run. The committed application guide
is the portable build recipe for this Linux x64 target.
