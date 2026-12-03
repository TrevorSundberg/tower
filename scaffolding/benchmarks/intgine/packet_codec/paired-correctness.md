# First paired packet codec correctness run

The frozen [packet codec fixture](README.md) at Tower revision
`40fb139c9c8c965fded412df010e71ba01c74a20` was unchanged in checkout
`82084d9f334c4d635c9642883ffb4bf35fcd4e5d`. Unity Burst and optimized and
unoptimized Tower matched all five expected lines in order for 0, 1, 17,
1,025 and 65,537 records.

```text
2166136261
2008781823
1488666762
2909731981
1206256466
```

Both ran on the same Intel Core Ultra 9 285K host with 24 logical CPUs,
approximately 63 GiB RAM and Windows 11 Home build 26200. Unity ran natively
on Windows. Tower ran as native Linux x86-64 code under Ubuntu WSL2 kernel
6.6.87.2 with Ubuntu Clang 19.1.1. The Tower distribution passed its pinned
member hashes. The compiler SHA-256 was
`1dd3f099ba90fa6347e688d2da9b3eef8f983af27befd62001a458ed0c12072f`.

The public sample specifies Unity 6000.2.10f1, which was absent. The run used
the authorized 6000.3.10f1 Editor (e35f0c77bd8e) and a detached project with
Burst 1.8.25, Entities 1.4.3, Collections 2.6.3 and Mathematics 1.3.2. The
minimal manifest and resolved package lock are in
[unity-6000.3.10f1](unity-6000.3.10f1/). The unchanged C# fixture uses the
`BurstDiscard` sentinel to reject managed fallback. The codec workload
uses a serial Burst job. The Entities package was present in the project.

On Windows, run the following from this directory with the authorized
Editor. The runner uses a short temporary project path for Unity package
import and checks for package metadata drift.

```powershell
.\run-unity-6000.3.10f1.ps1 -Editor 'C:\Program Files\Unity\Hub\Editor\6000.3.10f1\Editor\Unity.exe' -OutputDirectory '.\codec-receipt'
```

For Tower, use the [frozen native compilation commands](README.md#tower)
and the documented `--no-optimize` repeat. SHA-256 digests of the
correctness outputs and selected artifacts follow. Unity writes CRLF
and Tower writes LF.

| Artifact | SHA-256 |
| --- | --- |
| Unity output | `f562b64ff765b5a27f1f8a6618656e9c22a7d3ba31a113f4223042439ba9e4e6` |
| Tower output (both builds) | `99c72ed6f8c7510279407a4ebb113285347c9e212b87753fe881849bba3ea4c3` |
| Tower optimized ELF | `f32bc1aedcc5d71122ba3e3cb162697398d4d48566e7bc615b6115d5c40881f4` |
| Tower unoptimized ELF | `8a6f5ff6a9bde8f7ae0c3a1346b74f4215fb1fb7b2892e64bb00ff91613b29e7` |
| x86-64 Tower object | `3369d244bc49eb47ee4c4057724bb91405a718219a34b039e690366a0948f274` |
| ARM64 Tower object, cross-compiled | `5e6a1dd8ec157d9afe90b9621ea6b7edfe127d7c6e25a3f9c9bca65b4041804b` |

Raw and optimized Tower LLVM IR, object disassembly and separate LLVM
19 vectorization remarks were captured for both targets. The remarks
reported cost-model and loop-analysis barriers. The ARM64 object was
inspected on x86-64. The codec checks cover truncated-buffer refusal,
guard bytes and round trips. The frozen harnesses allocate and dispatch
differently, so their correctness runs establish checksum parity.
Matched safety and warm throughput measurements remain open.
