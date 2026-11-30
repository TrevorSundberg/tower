# Draw counted layout matrix on host 11

This supplement belongs to assignment a2c7f8e1-5cec-4270-b126-2397c05902bf.
The release binaries have the frozen candidate's hashes. The header comment
and C proof now document Draw's logical Buffer.size at its 24 reported sites.
Source tip, frozen candidate, original bundle prerequisite and the manager's
matrix commit are listed in that order in revisions.txt. source.bundle applies
on Tower 1db528e8505d4cd416f1c5f8aa6edf798b944e07. result.md records the five
layout families, source attribution and results. usage.md contains the ordinary
SDK build, link and run commands. include/ contains the package headers.

matrix-linux.log and matrix-wine.log show the 36 external C controls. Each
commands/count pair is offset/logical-size in bytes. Recording verified the
function arguments before returning. padding.err and narrow.err are intentional
negative controls for incorrect caller-supplied bounds and a truncated caller
offset. Both returned 1 from the test program. asan.log, tsan-retry-3.log and
matrix-pe-ubsan.log cover the successful instrumented tests. The preceding
TSan startup failures appear separately. The ordinary GPU fixtures executed
on the selected Quadro after the ABI proof. gpu-*.raw contain all captured
command, pixel, padding and guard bytes. No execution of Draw's complete
application or physical Windows is claimed.

## Replay

From this extracted supplement, set the paths below. Unpack the original
assignment archive (SHA-256
4e8c37179cb87da8d07ad2588819a27b5da117ecdb99b9aaeab5528d4ad2c855)
in the FROZEN directory first. The replay uses its verified hardware fixtures,
shaders, loader/layer packages and prior provider bytes. It builds the current
providers, links and runs the C controls on both ABIs, and compares both
executables and complete logs. The private X display must stay live through
Wine execution. Set PREPARED_SDK to use an existing SDK extracted from the
pinned packages, or leave it unset to install the checksummed SDK under D.

```sh
export PACKET="$PWD" FROZEN=/path/to/extracted/original
export D=/tmp/new-matrix-replay READER=/home/agent/projects/tower
export TOWER_TEST_DISPLAY=:140 TOWER_TEST_XAUTHORITY=/path/to/private-display-authorization
sha256sum --quiet -c SHA256SUMS
bash replay-matrix.sh
```

The pinned host-toolchain compile and link lines for the Linux object
consumer and DLL import consumer are in matrix.sh and build.log. The
ordinary SDK equivalents are in usage.md. Git bundle verification, full
artifact hashes and the independently repeated clean build are in
bundle-verify.log, release.sha256 and replay.log.
