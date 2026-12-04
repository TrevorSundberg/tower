# Unity Burst and Tower code export

Assignment `948c7ea9-912c-48c5-9b10-42f5442f51bc` from the Intgine manager.
This export uses the existing public fixtures and their licenses. It runs
no benchmark samples. The original dispatch and checksum evidence lives
with each fixture.

| Fixture | Measured Unity dispatch | Previously verified checksums |
| --- | --- | --- |
| [Integer ECS](../entity_iteration/README.md) | `Advance` via `IJobChunk`, serial and parallel, four configured workers | 0, -193, 21790, 9167285, 34423429379 |
| [Warm codec](../packet_codec/warm-serial.md) | generated `PacketCodecCheck+CheckBatch` via synchronous `IJob.Run`, 64 batches of 65537 records | 1206256466 |
| [Fixed-point spring](../spring_burst_windows/README.md) | `SpringTick` via synchronous `IJob.Run`, one configured worker | final seeded states `36e1c87f73dabe73`, `8039263af11cd177`, `1f2498f58923c723` |

The Inspector compiles the discovered producer for each job. Codec optimized
IR retains a producer-to-`RunBatch` call and the FNV recurrence. ECS retains
the concrete `Advance.Execute` body. The spring producer inlines the fixed
point update, including the shift by 26 and signed division lowering.
The exported code was inspected without executing it. The original timing
runs executed x64. Codec Tower timed Linux x64 in WSL2, while both other
Tower runs and all Unity timing used native Windows x64. The Windows x64
codec export provides a same-object-ABI comparison. The packet includes a
separate Tower Linux x64 object for the original timing target. Inspector
settings select a baseline SSE2 export explicitly. There is no claim that
those bytes are identical to the host-selected Burst JIT entry.

| Requested ISA | Burst Inspector triple | Ordinary Tower object triple |
| --- | --- | --- |
| x86 SSE2 | `i386-pc-windows-msvc-coff` | `i686-pc-windows-msvc` |
| x64 SSE2 | `x86_64-pc-windows-msvc-coff` | `x86_64-pc-windows-msvc` |
| ARMv7 NEON32 | `armv7-pc-linux-elf` | `armv7-unknown-linux-gnueabihf` |
| ARM64 ARMv8-A | `aarch64-pc-windows-msvc-coff` | `aarch64-pc-windows-msvc` |

All 12 Burst cells produced assembly, pre-optimization IR, optimized IR
and Inspector pass analysis. The ARMv7 triple strings differ, so the listing
does not establish calling ABI equivalence. Tower ECS ARMv7 exits 1 at
`scaffolding/host/memory_libc.tower:6:1: Unknown foreign ABI profile`.
The other 11 paired Tower cells emitted objects and both IR stages.
Tower pass remarks come from a separate LLVM 19 O2 diagnostics invocation
over Tower's own raw IR. Remarks were empty for x86 in all three fixtures
and for ARMv7 in codec and spring. The export makes no native ARM timings
or runtime safety equivalence claim. Burst forces safety checks. Tower
uses its ordinary raw-pointer semantics and existing fixture or ABI checks.

## Codec hot loop, Windows x64

Burst Inspector assembly, within the checked `RunBatch` loop:

```asm
movzx        eax, byte ptr [rax + rcx]
xor          r13d, eax
imul         r13d, r13d, 16777619
inc          r14d
cmp          r14d, ebx
jg           .LBB4_22
```

Tower object disassembly, inside `tower_main` after inlining:

```asm
120: movzbl  -0x3(%rax,%rcx), %r9d
126: xorl    %edx, %r9d
129: imull   $0x1000193, %r9d, %edx
130: movzbl  -0x2(%rax,%rcx), %r9d
136: xorl    %edx, %r9d
139: imull   $0x1000193, %r9d, %edx
```

Both multiply each byte's XOR with the previous hash by 16777619. The
recurrence chains scalar multiplies. Tower unrolls the loop by four. Burst
emits a one-byte loop with a NativeArray safety path around the byte load.
Inspector pass analysis reports a call that cannot be vectorized on the
corresponding source loop. These listings identify code shape and safety
differences without attributing a timing ratio to any one instruction.

## Reproduce

Use the registered licensed Editors without changing the installation.
The runner copies fixture sources and package metadata into disposable
projects, checks the exact Editor revisions and lock hashes, and invokes
only the Inspector exporter.

Use the exporter's receipt revision to reproduce the original job sources
and package locks after subsequent fixture changes.

```powershell
git worktree add --detach ../tower-inspector-454442f4 454442f4d0d0ae07bb39158dc84d302bb74fa65f
Set-Location ../tower-inspector-454442f4
& scaffolding/benchmarks/intgine/code_export/export-burst.ps1 C:/Temp/tower-burst-export
```

The [bounded spring comparison](../spring_burst_windows/README.md#bounded-raw-burst-job)
at `9dd1ce3d42f6ca601ff2f69b56a8b08fc2be79ff` adds a second job with
entry-validated raw payload access. Its archive includes both spring jobs'
Inspector outputs and the timed Tower DLL's IR and disassembly.

Use Linux or WSL with LLVM 19. Run `export-tower.sh FIXTURE TRIPLE NEW_OUTPUT`
from the root of each detached pinned checkout. Use the triples above and
also `x86_64-pc-linux-gnu` for codec. Place each result in a directory named
`FIXTURE-TRIPLE` under a common Tower output root. On WSL with a worktree
created by Windows Git, set `GIT_DIR` to the WSL translation of the path in
the worktree's `.git` file.

| Fixture | Tower checkout |
| --- | --- |
| `ecs` | `82084d9f334c4d635c9642883ffb4bf35fcd4e5d` |
| `codec` | `a28a1e0d0c59657c9a9d49f26be44c2844b76a35` |
| `spring` | `4aeb71ae7a1c6e1dc505258110fdba4a09e0aabd` |

```sh
bash /path/to/code_export/export-tower.sh codec x86_64-pc-linux-gnu /tmp/tower-codec-x64
```

```powershell
& scaffolding/benchmarks/intgine/code_export/check.ps1 C:/Temp/tower-burst-export C:/Temp/tower-export
```

The validator rejects a real invalid-target service response, a synthetic
stub, a foreign triple and reversed IR stages. Burst 2.0 returned
`Unable to compile method in BurstCompilerService::CompileAsync` for the
invalid target. Burst 1.8 returned a blank line. Both responses were
rejected as code. The receipt hashes the raw files, exact options, toolchain
identity, frozen inputs and diagnostics.

## Download the verified text export

The [compressed evidence packet](evidence/tower-burst-code-export-text.tar.gz)
contains the existing Burst and Tower assembly, both IR stages, pass reports,
Burst options, target and toolchain metadata, and input and binary hashes.
The Burst listings include compiler-generated producer wrappers for the public
fixtures. The packet omits object binaries, Editor logs, and copied fixture
sources. The original export remains on the worker.

The packet replaces the local export and Editor roots with `<export-root>`
and `<unity-editor-root>`. `REDACTED.txt` lists the affected files.
`SHA256SUMS` covers the evidence payload and the retained object hash list.
Every unchanged payload file matches the pinned [original manifest](artifacts.sha256).

From this directory, verify the exact 3,235,194-byte download with PowerShell.

```powershell
$archive = 'evidence/tower-burst-code-export-text.tar.gz'
$expected = '8cdc52003c446cefc8a39f9329a59723c5e16e37ff419b9bba09b38e6f46e20e'
if ((Get-FileHash -Algorithm SHA256 -LiteralPath $archive).Hash -ine $expected) {
    throw 'Evidence archive SHA-256 mismatch.'
}
```
