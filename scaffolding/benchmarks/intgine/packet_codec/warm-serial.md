# Warm serial packet codec measurements

This follow-up uses the host, Editor, pinned packages and Tower compiler
from the [paired correctness run](paired-correctness.md). A separate first
timing pass was discarded because it overlapped publication verification.
Windows process CPU snapshots immediately before the measurements were 0.08%
for Unity and 0.10% for Tower across the host's 24 logical CPUs. Unity ran
first, then Tower under Ubuntu WSL2. The host boundary remains part of the
comparison.

Each sample encodes, hashes and decodes 64 batches of 65,537 records. Both
reuse a 458,761-byte wire buffer, including the two guard bytes. Unity also
uses an 8-byte result buffer. Five warmup samples preceded 21 measured samples
per implementation. Allocation, package import, process startup, compilation,
the short-buffer correctness probes and result printing are outside the timed
interval. All batches check decoded fields and guard bytes. Each sample
checks the final checksum against 1206256466. Unity calls the warmed Burst
job synchronously once per sample. Tower calls its batch function from the
serial native loop. No workload workers overlap in either path.

| Measurement | Unity Burst | Optimized Tower |
| --- | ---: | ---: |
| Wall time min / median / p95 / max per sample (ms) | 94.174 / 94.838 / 95.166 / 95.330 | 27.882 / 27.928 / 28.078 / 28.081 |
| Process CPU time min / median / p95 / max per sample (ms) | 78.125 / 93.750 / 109.375 / 109.375 | 28.074 / 28.116 / 28.266 / 28.270 |
| Records/s at median wall time | 44.23 million | 150.18 million |
| Process peak while running the harness | 1,030,176,768 bytes, Windows Editor working set | 1,536 KiB, Linux maximum RSS |

Unity wall time uses Stopwatch and CPU time uses TotalProcessorTime at
roughly 15.625 ms resolution. Tower uses Linux monotonic and process CPU
clocks. The two process peak figures include different runtimes and startup
work. Per-sample allocation counters, retained process memory and hardware
worker traces were unavailable. Buffer sizes describe the explicit retained
workload storage.

Unity force-enables Burst safety checks. Tower checks the declared available
length before accessing the wire fields and verifies surrounding guard bytes.
Its raw pointer accesses lack Unity's NativeArray per-access and job safety
checks. The timing is for these specific configurations. The subsequent
Inspector export captured the measured codec job on four architectures.
Matched runtime safety, native ARM64 timings and parallel codec throughput
remain open. [Paired listing and compiler output](../code_export/README.md)

## Reproduce

To inspect the **timed kernel**, generate its two harness sources and emit a
Tower object with the following command from a Linux checkout with LLVM 19.
Supply a new output directory per triple.

```sh
bash scaffolding/benchmarks/intgine/packet_codec/emit_tower.sh i686-pc-windows-msvc out-x86
(cd out-x86 && sha256sum -c SHA256SUMS)
```

At source revision `a28a1e0d0c59657c9a9d49f26be44c2844b76a35` the
Windows x86, x64 and ARM64 objects were COFF. Linux x64, ARMv7 hard-float
and AArch64 produced ELF. Linux `i686-pc-linux-gnu` exited 1 with
`Unsupported target memory layout`. The export retains raw and optimized IR,
the object header, disassembly with relocations, generated inputs, toolchain
identity and hashes. The separate LLVM 19 O2 diagnostic pass produced empty
remarks files for Windows x86 and Linux ARMv7. Each successful export had
the packet loop in its raw IR and the FNV multiply and expected checksum in
optimized IR. These objects include an external reference to the Linux clock
used by the timing harness. Object emission alone measures no target runtime.

Generate the two timing harnesses from the unchanged correctness fixture
with Python 3 from the Tower checkout root.

```powershell
$fixture = 'scaffolding/benchmarks/intgine/packet_codec'
$timing = Join-Path $PWD.Path 'codec-timing'
New-Item -ItemType Directory -Path $timing
python "$fixture/make-timing.py" $fixture $timing
```

Use the detached project's pinned manifest and lock as in the correctness
runner. Place the generated PacketCodecCheck.cs in its Assets/Editor.
Set INTGINE_CODEC_OUTPUT to a new absolute CSV path. Run the same Editor
command with `-executeMethod PacketCodecCheck.Run`, then verify the manifest
and lock hashes stayed unchanged. CSV columns are wall nanoseconds, process
CPU nanoseconds and checksum.

Use the Linux commands from the same physical host. Run Unity and Tower
sequentially after checking host activity.

```sh
bootstrap/linux-x64/towerc codec-timing/check.tower \
    --target x86_64-pc-linux-gnu --cc clang-19 --emit exe \
    --optimized-ir codec-timing/optimized.ll -o codec-timing/check
/usr/bin/time -v -o codec-timing/tower-process.txt \
    codec-timing/check > codec-timing/tower.txt
```

The Tower output repeats the CSV columns as three successive lines. Verify
21 samples and checksum 1206256466 before computing distributions. The p95
uses nearest rank. The measured Tower executable SHA-256 was
`8a6955919030bf4a3013e5cf0296111eb1b50118ad1038569b71376a275380b6`.
The raw Unity and Tower timing output SHA-256 digests were
`7aa0f8e7f0d3ba250a650ffaef69cbf645be75e1686d053873c89de9840fb102`
and `72dd2b3f16e634b88b697e4ec76b68a091532a6f7447f62a40b0519d4788eea6`.
