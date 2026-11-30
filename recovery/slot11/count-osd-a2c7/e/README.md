# Optional Draw OSD encoder recording proof

This supplement for assignment a2c7f8e1-5cec-4270-b126-2397c05902bf
adds the two Draw-reported production OSD shapes on top of the d4e694e5
C matrix. revision.txt identifies the candidate. Import source.bundle on
Tower 1db528e8505d4cd416f1c5f8aa6edf798b944e07.

osd-expected.txt contains the expected output from the reported OSD
parameters and the two boundary cases. osd-actual.txt contains the
matching native records. matrix-linux.log and matrix-wine.log each
contain the complete 38-case run. For each call, the checked recording PFN
compared the original recording primary, VkBuffer handle and offset for
indirect arguments, count buffer handle and offset, maximum and stride. A
recorded result of one is synchronous host-side command recording. OSD was
tested with an external C caller and recording PFN. Execution of the Draw
encoder is owned by Draw. Physical Windows was not exercised here.

The Linux ELF provider, x64 PE DLL and import library matched the
frozen ea062c4b release binaries in the original assignment receipt.
release.sha256 identifies every release provider and proof executable.
Usage and ordinary external C link commands are in usage.md. The exact
host-toolchain commands and link maps are in build.log and matrix-*.map.
The Linux ASan/LSan, successful tsan-retry-2 and Wine trapping UBSan
receipts preserve the full matrix. tsan and tsan-retry-1 are separate
startup failures. Only the test input was extended.

## Clean replay

Extract the original assignment archive (SHA-256
4e8c37179cb87da8d07ad2588819a27b5da117ecdb99b9aaeab5528d4ad2c855)
to FROZEN. Supply a running private X display for Wine.

```sh
export PACKET="$PWD" FROZEN=/path/to/extracted/original
export D=/tmp/new-osd-replay READER=/home/agent/projects/tower
export TOWER_TEST_DISPLAY=:141 TOWER_TEST_XAUTHORITY=/path/to/private-display-authorization
sha256sum --quiet -c SHA256SUMS
bash replay-matrix.sh
```

PREPARED_SDK optionally names a checksummed extracted SDK. Otherwise
the replay installs the pinned Debian packages in D. It verifies the bundle,
builds the providers and external callers from a clean checkout, compares
the binaries and the complete 38-case logs, and checks the four independent
OSD expectations. replay.log records the completed replay on host 11.
