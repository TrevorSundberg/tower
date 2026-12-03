# Standalone Intgine on native Windows and instrumented WSL

Assignment 48cd94a1-03a5-4775-a596-94989f95e923, from the Intgine manager acting
on the owner's standalone priority. Fixture and package source
`48cd94a103a51775a59694989f95e923dfbe86db`. The host was Windows x64 build
26200 on an Intel Core Ultra 9 285K with 24 logical CPUs and 63.3 GiB RAM.
Before sizing the runs, WSL2 reported 47 GiB RAM, 46 GiB available, 16 GiB swap
and 907 GiB free on its Linux volume. The Windows volume had approximately
255 GB available. The pre-sizing WSL load average was 0.21 / 0.09 / 0.03.
All runs were serial. Timing here is one instrumented sample per case.

## Native Windows x64

From the detached fixture source at the pinned revision, using Clang/LLVM
19.1.1 and the existing Linux .NET SDK 8.0.408:

```bash
DOTNET="$HOME/.local/tower-dotnet-8.0.408/dotnet" \
    bash scaffolding/benchmarks/intgine/standalone/package.sh NEW_DIRECTORY
```

The package's Linux checks passed, including all entries in its 17-body
revision manifest against the C# host and the fresh Linux scene. The
package also checked the PE import table and three ABI exports. In native
Windows Command Prompt, from the new package's app directory:

```bat
dotnet Standalone.dll native-check < 17.in > win-17.bin
dotnet Standalone.dll native-check < corrected.in > win-corrected.bin
```

Both commands exited 0 and their SHA-256 digests matched the corresponding
entries in `outputs.sha256`. A repeat with `COREHOST_TRACE=1` resolved
`Microsoft.NETCore.App/8.0.16/coreclr.dll` and reproduced `win-17.bin`.
The x64 CoreCLR file version was 8.0.1625.21506 (commit
`efd5742bb5dd1677fbbbeb277bcfb5c9025548e5`). Windows SDK 9.0.300 and muxer
10.0.11 were installed. See [hashes](identities.sha256). This exercises the
native Windows PE DLL through the managed per-tick state check. Forward native
timing belongs to the [earlier WSL evidence](../abdf7d74_wsl/README.md).

## Graph and Fast

Reuse the earlier WSL native `tower-execution-tests` build used for the
published prediction fixture at `06f232884e940b714fc0aed5b40aad01aa96e458`.
Its executable digest is in [hashes](identities.sha256). The command below
feeds the actual standalone entry and imports to the existing instrumented
test runner. It generates the inputs with the packaged .NET host, compares
fresh managed and Linux native output, then checks each accepted temporal
revision byte for byte. The runner asserts zero checkpoints and requires
zero guest dispatches and zero changed writes for identical input.

```bash
bash scaffolding/benchmarks/intgine/standalone/evidence/48cd94a1_windows_temporal/reproduce.sh \
    PINNED_SOURCE_ROOT PACKAGE_DIRECTORY \
    "$HOME/tower-prediction-87b3108c/native/tower-execution-tests" \
    "$HOME/.local/tower-dotnet-8.0.408/dotnet" NEW_EVIDENCE_DIRECTORY
```

Both engines recorded one body and one tick in modes 0 and 1. The
three-tick sequence changes the third Y command byte from 39 to 40,
resubmits identical input, then undoes the edit. The correction dispatched
4,288 Graph guest occurrences and reused 303,757. Fast dispatched 4,281
and reused 239,460. Recorder dispatches were 439 and 454 respectively.
Both report 185 memory bytes changed and three changed stdout writes with
unchanged identities, covering nine changed output bytes at write offsets
120, 144 and 160. The first two frames have no changed writes. Undo
reproduced the original bytes with the same dispatch counts. The identical
revision dispatched zero guest and recorder operations and produced zero
changed writes. The smaller late X correction (112 to 113) and the
one-tick clamp edit (100 to 110 with Y at zero) both dispatched work and
reported zero changed writes. The clamp edit changed 84 memory bytes on
both engines, consistent with intermediate changes converging before
output. Separate one-body 10 to 11 cases also changed output on both
engines.

Graph/Fast in-process correction time for the late Y case was 5.02/4.55 ms,
with approximately 110/114 MB of reported index storage. Those index
figures cover the runner's indexed history accounting. The corresponding
complete-process peaks were 175,596/179,180 KiB, including compile and trace
collection. In-process timing excludes trace serialization. See
[metrics](metrics.csv), [process samples](process.csv),
[dispatch totals by source module](dispatch_by_module.csv), and
[write receipts](effects.txt). The runner's later-body counter keys off the
older prediction fixture's named helper and gives no independent-ring
evidence for this entry.

## Rejected revisions and limits

- A third-tick X edit from 112 to -90 reached a new control path in both
  engines (Graph at global span 25161 in `scene.tower`'s clamp and Fast
  at 22461 in `fixed_math.tower`'s magnitude function). Both rejected
  appending the third command to the two-tick input and deleting it
  from the three-tick input at global span 26807 in `main.tower`'s EOF
  check. These are seven-, eleven-, or fifteen-byte input formats, with
  the rejected length edits using eleven and fifteen bytes.
- Initial recording passed at one body by seven ticks (Graph 981,702
  history rows, Fast 977,180) and failed at eight ticks. It passed at
  eight bodies by one tick (Graph 997,800 rows, Fast 992,803) and failed
  at nine bodies by one tick, a seven-byte input. Graph reported
  `Temporal opcode history exhausted or missing a producer` with zero
  source offset. Fast reported `Cannot retain Fast instruction output`,
  at global span 25987 in the scene loop for eight ticks and 27176 in
  the output-byte loop for nine bodies. The configured ceiling is
  1,000,000 history rows. The diagnostic does not distinguish all refusal
  causes and the runner exposes row counts only for accepted revisions.
- The 17-body header alone passed both engines. One tick failed at
  startup on both, before any repair or independent-ring comparison.
  The original package's 17-body clamp input also failed at initial
  recording, with Graph's generic history diagnostic and Fast
  `Unsupported temporal Fast instruction` near global span 22676 in
  `fixed_math.tower`'s multiply function. The 17-by-33 temporal edit
  sequence was therefore left outside the production limit. Its clean
  oracles remain in the package check directory.

[Failure receipts](failures.txt) give backend text and global offsets.
This evidence changes neither the compiler nor the fixture. Temporal
insertion/deletion, the 17-body independent ring, LLVM instrumentation
and compiler self-application remain unqualified by these runs.
