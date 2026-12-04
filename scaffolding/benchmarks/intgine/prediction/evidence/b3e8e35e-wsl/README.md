# Standalone prediction receipt reproduction

Assignment `b3e8e35e-082e-5f27-ba46-a5ec05fbb78d` from the Intgine manager.
Fixture and collector checkout `b3e8e35e082e5f277a46a5ec05fbb78d4f8a7913`.
Windows x64 host, Intel Core Ultra 9 285K, Ubuntu WSL2 x86-64
(kernel 6.6.87.2-microsoft-standard-WSL2), native Linux Release caches,
clang-19, Windows .NET SDK 9.0.300. The comparison is functional.

| Artifact | SHA-256 |
| --- | --- |
| check.sh | `802d8f14dde74968e701ce59a15453987eff509c68e9279390ebfec648406cee` |
| measure.tower | `9266dc6ad19d65761aa9c007ef90edc484c2d68ad1a227d38570ac77bb146580` |
| latency.sh | `ba1993b461c17a57818d2758abfbd234cdb0bde694ba8ddbb4500723e764db7e` |
| towerc | `4f0824daa99167586a34d10fc327b78dc76a7fbd441f5165103f9ef76ddbe31a` |
| 22-column tower-execution-tests | `75ab7f4d19c2b2c7deeaecdeec136037ce44d19489d2dea6058b4097c06d494b` |
| 13-column tower-execution-tests | `9b63e6c5bf0cf1f5991a54e1a7f897dc97dd22d0f2864601c5bcc7e11e18c18d` |

The 22-column runner matches the [phase build receipt](../ace46216-phases/README.md)
at compiler revision `ace4621627a0b7bba0ceb17278ce47de473facb4` with the
benchmark-only measure patch. Its local build manifest matches the
`measure.tower` hash above. The 13-column runner and shared `towerc`
match the [prior native artifacts](../06f23288/artifacts.sha256) built at
`9e839a5c54eacde39ab13263f99ad4741a573673`. The earlier runner's
`measure.tower` hash was
`315ac7aed0264186bbb87563755f3aa167a126bfd701f7bd3f5795cdb74f74e6`.

The new detached fixture and raw logs are under
`/home/trevor/prediction-receipt-b3e8e35e.6P5q1o/`. The first setup
attempt exited 1 with NETSDK1045 because the installed Linux .NET 8.0.408
SDK cannot target the project's .NET 9. The fresh retry used the existing
Windows SDK through the collector's WSL path conversion. The old caches and
raw receipts were left in place.

Run from the detached fixture. `build22` is a new directory with symlinks
to the phase runner and the prior native `towerc`. `build13` is the
prior native cache directory. Every output directory must be fresh.

```sh
export DOTNET='/mnt/c/Program Files/dotnet/dotnet.exe' SAMPLES=1 CPU=2
d=scaffolding/benchmarks/intgine/prediction
bash "$d/check.sh" "$build22" "$out/windows-stable22" stable   # 0
bash "$d/check.sh" "$build22" "$out/all22" all                  # 1
bash "$d/check.sh" "$build13" "$out/stable13" stable           # 0
bash "$d/latency.sh" "$build22" "$out/latency22"                # 0
```

Both formats retained all eight scene rows and four boundary rows per
backend, including the original header. Each collected CSV matched its raw
header and accepted numeric rows byte for byte. The 22-column wall interval
equaled the sum of the four phase counters on every collected row.
Deterministic counter columns shared by both formats matched for every
stable revision. Identical scene and boundary edits dispatched zero guest
and recorder opcodes, changed zero input or memory bytes and produced zero
changed writes, creations or retirements.

Clean native outputs matched the oracle and retained execution checked the
same expected bytes. The latency setup and all 24 latency runner invocations
passed. All 16 published 8/64-tick frozen input and oracle hashes matched.
This run adds no latency ranking.

In all mode, Graph accepted effects retirement and the boundary flip.
Fast rejected both. Both accepted the 64-tick stress identity and rejected
scene deletion, scene insertion and boundary deletion. Each rejection
exited 1 with `Temporal repair requires a new control path` and kept its
one accepted initial row, with the rejection text preserved in the raw log.
The all-mode command retained exit 1.

[Rows, statuses and artifact hashes](rows.csv) ·
[Stable fixture hashes](stable-fixtures.sha256) ·
[Frozen hash verification](frozen-check.log)
