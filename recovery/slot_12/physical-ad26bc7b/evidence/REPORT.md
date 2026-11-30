# Slot 12 Vulkan physical-device selection

Review commit **1da5ecafa6ab25cfb089dc8f4e3e398fe9cb1b93** contains the shared Tower selection function, its two callers, the recorder and the journal. The one-commit bundle requires **f1b1c29a3177b277a3c4b51e9f39108c08d0b4b7**, including slot 11's Win64 qualification. The measured commit on assigned parent **aaf4a6c8e17941978a6f28a2cc906d19879fa5be** is **a692a9aeeaced8e47581a97d280169233d73d68b**. All Tower and bootstrap inputs match. Both bundles and their required parents are identified in the packet. Publication belongs to the rendering manager.

The enumeration list is freed when selection returns. Its handle remains valid until instance destruction. The counted opener lends storage for the first core-properties result and consumes the limits later. Raw clear honors the caller's index. Counted uses zero. The Linux DSO, its sixteen exports, the Win64 DLL and its import library match their frozen bytes.

## Evidence

* The four optimized normal Linux entries completed on the RTX 3090, Vulkan 1.3.289, NVIDIA 565.57.01. Both clear paths returned all 32 expected bytes. Both counted paths returned all 112 expected bytes. Every fence signaled and every explicit healthy run reported zero warnings/errors. The dedicated SDK fixture checked explicit, implicit external and forced layer configuration. GDB recorded five successful teardowns and five teardowns after a downstream failure. Raw index 1 and both strict counted argument entries exited 1 as expected.
* The Tower driver recorder covers fourteen cases, including two distinct handles, reduced counts, positive and negative results, early refusals, the UUID chain and downstream counted limits. A separate allocation trace observed all ten allocations freed. On the real adapter, GDB denied the handle-list allocation on each of five entry routes before and after the change, checked breakpoints for later device work, and matched the messenger and instance releases.
* Full process medians were 0.30–0.31 s after the change. Clear peak live Tower allocation fell from 152 to 144 bytes. Counted stayed at 1752 bytes. See JOURNAL.md and profile/ for wall/user/system time, RSS, isolated selection time, compile worker counts, ordering and hardware.
* All four address-instrumented GPU entries passed with leak checking disabled. The isolated recorder passed ASan with leak checking, and native and TSan stress completed 448 simulated cases each. Full raw LeakSanitizer reported 3511 bytes in eight allocations on both revisions. Full-driver TSan reached main and faulted on both revisions. Some attempts stopped at the sanitizer's pre-main personality check. The failing statuses are retained. Tower source-level UBSan and execution of the four new Win64 PEs remain open.

| PE | SDK imports | SHA-256 |
| --- | ---: | --- |
| Tower startup | 2 | `6091e3169b6f0e2fd67d238067b07704683717644ca1c10a28d9e7f9bedd3c96` |
| CRT startup | 2 | `3f0df273dba4f54b2097fd2a1bddf23eda77fe421c5ce4df8058f16dadc0f0b8` |
| Tower startup | 5 | `6c248915a98f7face386446531c7d6dcdf2f3af7c27474c52542aa6a1826e216` |
| CRT startup | 5 | `a8b093e35053b37eae18fa3bd0c40295ca2377ffcfef80a34cb24296973a9fd0` |

## Replay on slot 12

Extract the archive into an empty directory. From there, run the following with the authorized Tower reader, a new work directory, and the frozen 531a3f73 packet. That packet must have SHA-256 `64a1154cb93d683a2e0f7252223e934590c6da4c849870932a3fb64dd13167b6`. The replay checks its 427 manifest entries, retrieves the authorized fixture, verifies the bootstrap, host tools and MinGW packages, builds current Linux and Win64 outputs and compares all thirteen packaged binary hashes. The hardware checks require the recorded ICD, validation layer, tool paths and SDK sysroot.

```bash
sha256sum --quiet -c SHA256SUMS
bash commands/replay.sh "$TOWER_GIT_READER" "$NEW_DIRECTORY" "$ACCEPTED_531A3F73_ARCHIVE"
```

The review replay receipt is logs/replay and logs/replay.exit. Set PINNED=1 for the alternate bundle on the original SDK. To repeat measurements and sanitizer runs after replay, set WORK to its directory and run `bash commands/reproduce-measurements.sh "$TOWER_GIT_READER"`. That command returns nonzero when any sanitizer suite fails.

The packet contains the Git bundles, patch, journal, frozen reference hashes, optimized executables, guarded byte files, complete device output, process exits, allocation and teardown traces, compiler depfiles, Win64 imports, timing samples, sanitizer link maps and instrumented function bodies. The preliminary replay used an intermediate journal revision. The final receipt names the review commit.
