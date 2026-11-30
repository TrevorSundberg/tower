# Slot 12 Vulkan instance ownership

Local review commit `fcead218ae8c205e9d751a328392602a68f53f17` shares
instance creation, the validation descriptor chain, proc lookup, and the
debug messenger across the raw clear, SDK clear and counted entry points.
Each caller opens and releases its own device. No public SDK exports changed.
Rendering owns publication.

| Input or output | Identity |
| --- | --- |
| Assigned SDK | `4fa39da798ff52e17398e22cab2f56b207aaf430` |
| Accepted before packet | `9ec19d2c-fe9b-4374-b8ba-23f5522d9b36` |
| Before packet SHA-256 | `9da89f4a47b32edf2e7c44480a56ae60996383af2ad3a1206a6720772fd20614` |
| Measured candidate | `e30155e40426b80a3ea07b922ef91da09d5fb0b3` |
| Published SDK review parent | `437942c6a2575765141569836e1312addb3b6a76` |
| Review bundle SHA-256 | `b8044482286c095fe54357a05a81b46576defb35f70e10c2f48d7640b0693f95` |

The review parent adds slot 11's Win64 stored-color-copy qualification.
Every Tower file and bootstrap input matches between the measured and review
candidates. The Linux DSO, Win64 DLL and import library match the frozen
release. The default bundle and the pinned bundle each contain one commit
and require their named parent. Journals, patches and both trees retain
the concurrently published documentation appropriate to each parent.

## Results

On the discrete RTX 3090, NVIDIA 565.57.01, Vulkan 1.3.289, all four Linux
programs completed the fence, reported zero warning/error callbacks and
matched the frozen stdout and full byte records. Outputs were 32 bytes per
clear and 112 per counted entry. The SDK argument fixture exercised the
same external-layer parser used by Wine, on Linux. In that mode the guest
reported `externally_configured layer_status=unverified` and installed its
messenger. Loader output independently identified the active instance and
device validation layer. A force-enable control reproduced two loader
warnings, preserved the pixel output and exited 1.

Both descriptor graphs passed the Tower recorder. It invoked the real
callback during instance construction and destruction and verified all
partial ownership paths. Twenty live process traces verify the exact
application names, instance and messenger identity, matching debug
descriptor and callback address and successful device/messenger/instance
release sequence after healthy and failed work. Thirty-two further
traces check individual create and lookup failures, clobbering output
slots, release behavior, first diagnostic, callback counter and exit.

Median process wall times were .30 s for clear and .31 s for counted on
both builds. The explicit and external SDK fixture also took .31 s.
JOURNAL.md gives CPU/RSS, per-entry setup durations, worker counts and
allocation totals. Full-process raw leak checking reported 3511 bytes in
eight allocations on both builds. Full-driver TSan failed on both builds.
The isolated recorder passed ASan with leak detection and TSan. A separate
four-thread TSan run accumulated all 256 callback increments. Source-level
UBSan and Win64 device execution of these four PEs remain open.

## Replay and evidence

On slot 12, extract the evidence packet and run the following with an
authorized Tower Git reader, an unused directory and the accepted packet.

```bash
sha256sum --quiet -c SHA256SUMS
bash commands/replay.sh "$TOWER_READER" "$NEW_PATH" "$ACCEPTED_PACKET"
```

Set `PINNED=1` to replay the measured commit. The recipe uses the packaged
Linux x64 towerc, LLVM 19, published shader sources, Debian MinGW tools
and sysroot, and the NVIDIA ICD. The prior slot's checksummed tools and
Linux sysroot must be available at the paths in commands/env.sh and
build/tools.sha256. Windows tool package names and hashes are recorded in
build/win-debs.sha256. The recipe builds shaders and validates SPIR-V,
links both before and after Linux and Windows binaries, checks two and
five SDK imports and compares all executable hashes. On another machine,
a different device, loader, compiler, sysroot or linkage can change output
or invalidate the byte comparisons.

* HEAD, PARENT, TREE, source.patch, validation-instance.bundle and pinned/
  identify the review and measurement sources.
* EXECUTABLES.sha256 and bin/ contain the exact before and after binaries.
  Entries under control/ are the two-import PE controls. caller.exe uses
  conventional CRT startup and counted.exe uses ordinary Tower startup.
* oracle/ contains the checked Git fixture blobs and independent byte
  references. logs/fixture and logs/oracle record the Git comparison and
  separate 144-byte Tower layout calculation.
* results/ contains full stdout, bytes, loader logs, callback counts, exit
  codes, actual handle traces, individual failures and allocation events.
* profile/ contains individual alternating samples, including warm-up.
  build/ contains depfiles, dynamic bindings, import tables, the DSO
  export inventory and the caller/provider audit. san/ contains sanitizer
  maps, logs, startup failures, and the instrumented functions.
* commands/ contains invocations and reproductions, including the Tower
  callback stress, independent layout oracle and setup interval probe.
  logs/ preserves the original aggregate-initializer diagnostic, duplicated
  literal result, sanitization failures, commit reconciliation and both
  clean replays. SHA256SUMS covers the full packet except its own manifest.

Both clean replays on slot 12 completed. Each reproduced all 25 entries
in EXECUTABLES.sha256 byte for byte and ran the four Linux paths and all
three SDK layer configurations. The shared checkout's existing edit was
preserved. Run `bash commands/verify.sh` to verify the packet manifest
and correlate both replay receipts with the raw result files.
