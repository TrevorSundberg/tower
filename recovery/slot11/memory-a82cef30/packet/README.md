# Host 11 image memory SDK handoff

Assignment a82cef30-d0a2-4a7a-95af-3950dec4529a. The bounded Git bundle
advertises HEAD and refs/heads/rendering/win64-image-memory-sdk-a82cef30.
The prerequisite is Tower 21e0d03be39e256504d74702b4d75ad0416c8fb5.
The revision, commits, change-stat and bundle-verify files identify the
candidate. The worker made local commits. Integration belongs to rendering.

## Replay

Extract this archive, change to its root, and run on host 11.

```bash
TOWER_READER=https://github.com/TrevorSundberg/tower \
PREPARED_SDK=/tmp/finish-cce07bd9/sdk bash ./replay.sh
```

The reader must have the contract base and ordinal-13 base a2b0899a.
The recipe verifies the manifest and both bounded bundles, fetches the
candidate by its named ref, uses a new directory/display/prefix and reports
phase failures with the full logs. This is a Wine Win64 hardware replay.
The default arm needs only the enclosed ordinal-13 packet and the prepared
SDK. For a released Win64 provider set absolute PROVIDER_HEADER and
PROVIDER_OBJ paths, or PROVIDER_HEADER, PROVIDER_DLL and PROVIDER_LIB for
a DLL pair. The external comparison checks the same success rows and a
different public slot for a clobbering allocation error. The provider was
pending at SDK qualification. Native Windows execution is outstanding.

## Evidence

- results.md contains device identity, per-case allocation and guarded bytes,
  recording results, accounting, comparison timings and instrumentation limits.
- ordinal13.tar.gz is a byte-identical copy of the 84bd5154 packet including
  its original bundle, headers, objects, release map, loader, CPU oracle and
  frozen capture. Its private historical experiments are preserved inside
  that sealed input. This job uses the ordinal-13 release DLL as planner.
- evidence/baseline is the first run of the retained fixture before editing.
  evidence/first-prefix records the failed diagnostic check during Wine
  initialization. The later fixed run isolates the same prefix message.
- evidence/qualification holds the ordinary and trapping-UBSan recording
  and device PEs, actual x86-64 COFF relocations, per-case stdout/stderr and
  exit statuses, native Linux ASan outputs, exact command logs, module loads,
  validation, and the checked compressed device stream. guarded-ranges.sha256
  has case index, stream offset, guarded length and digest per image.
  probe-address and probe-thread are Win64 availability probes.
  The old library's intentional negative link is old-link.log and .exit.
- The Wine timing files contain elapsed/user/system seconds, process peak RSS
  in KiB and exit status. The driver selected the discrete Quadro. The C
  recording doubles execute in separate Wine processes without GPU work.

The final named bundle replay is in evidence/final. Both device streams matched the qualification stream, and all four phases exited zero.
