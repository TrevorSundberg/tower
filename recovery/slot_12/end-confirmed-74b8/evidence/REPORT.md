# Confirmed Draw command-end ABI, host 12

Assignment 74b8d178-60a7-4834-84b5-195e888fe18d. Tested HEAD
`09769704305dbf8a1637e77012a9a2d90a844ff9` supersedes the provisional
two-argument end export at `f2d1b9392b52c53fc8a515b26e5a29026abcf632`.
Recompile clients with the five-argument header. The shared submit export
keeps its existing ABI. The three bundles advertise the same SHA-1 HEAD.

| Bundle | Prerequisite |
| --- | --- |
| command_end.bundle | 163976c1bcd89130e2a9c2f75d4c9cf6659ee8ef |
| from_frame_submit.bundle | 08a30b04956d0443c74ee9a3dbbc1acbeff23ba6 |
| from_provisional.bundle | f2d1b9392b52c53fc8a515b26e5a29026abcf632 |

The implementation is 42ffa848, tests 9b29596a. The tip updates the
contract and journal. See frame_submit.h, the compiled contract example
in example.c, the complete field/lifetime contract in contract.md and
the emitted code in exports-disassembly.txt. Tower used existing local
Git objects and the SDK. The manager owns publication.

The parameter order is out, commands, wait, stage, signal. On success the
helper writes the original addresses and counts into the destination.
The stage pointer is forwarded even when the wait count is zero. On end
failure the entire destination and its guards retain their original values.
No reads of the output are needed. Caller profiling and the optional fence
on the separate submit occur after success. The command-only synchronous
API, caller teardown, fence scheduling and queue retirement keep their
documented behavior.

**Native recording.** Raw Vulkan via the C header, an external Tower call,
and a C call through the production ELF each passed 17 end cases. The eight
wait/signal/later-fence combinations ran with success and −4. One success
case also supplied a stage with zero waits. The stub verifies untouched
guarded payload on entry to end. A failing end produced only E. A successful
end produced end, profiling, submit, host release in that order. All five
C arguments, Vulkan field layout and exact slot addresses are exercised.
The earlier submit-only controls still run. All output is in abi-checks.run.log.

**Selected hardware.** RTX 3090 10de:2204, NVIDIA 565.57.01, API 1.3.289.
Raw and shared binary paths used complete descriptors with no subsequent
field edits, returned pending, then completed both fences after host release.
Each saw its GPU event and zero validation warnings/errors. The ordinary
offscreen control and five-argument clear and counted paths matched the
accepted stdout, complete allocations, command records, and tight pixel
hashes. The separate loader audit matched one end to the single submitted
command and one submit fence to the completed fence. Pixel results were
112233ff x4 for clear and count zero, 4080bfff x4 for one. The 32-byte
allocation at offset 4 with pitch 12 and span 24 preserved all guards.

**Injected failures.** For each ordinary fixture the injected end −4
exited 1 after just the end, before fence creation and submit. Submit OOM
exited 1. A wait failure after a real submit exited 1 after queue drain
and without mapping. Synthetic terminal drain failure aborted (134) before
cleanup. The standalone synchronous matrix returned 0, terminal 134.
Each nonterminal lane reported zero validation warnings/errors or callbacks
before failure. Abort terminates before the final validation tally.

**Instrumentation.** Recording and synchronous matrix passed ASan+LSan,
with Clang UBSan in the external C transport. The GPU clear, counted and
shared gate passed address-only. Full leak checks repeated prior totals
of 3511 B/8 allocations (clear), 4075/14 (counted), 3560/11 (both gate
modes). The five-argument TSan binaries failed startup at the container's
denied personality call (139), including the recording retries. There is
no successful TSan coverage for this revision or source-level Tower UBSan.
Instrumented end IR, link maps and per-attempt statuses are included.

**Ownership and open checks.** Draw confirmed the ABI at
30b66f597b33c6f88964779f0ab1b87e847dc839 and reported 31 cases in each
of two configurations plus linked Vulkan 1.4 frame parity for its prior
submit integration on Draw slot 10. Host 12 verified the five-argument
end export only with Tower's fixtures and independent Vulkan-header
transport. Draw linking this new end object, actual presentation and
device loss, other platforms and noncoherent staging remain unverified.
Medians and full samples appear in medians.txt and samples/. Each .time row
is wall ns, child user µs, child system µs, peak KiB. Clear and counted are
whole processes with validated outputs, five paired runs, no overlapping jobs.
Compiler profiles use three samples at one and four workers, comparing object
bytes at one common source path. Environment and hardware are recorded in
environment.log. No verified frame-loop, throughput or GPU-only timing.

## Replay

On this host, extract the archive and run from the manifest directory.

```bash
REPLAY=$(mktemp -d) LOCAL_TOWER=/tmp/frame-1c0e/src bash replay.sh
```

The script verifies the manifest, clones only a local object store, checks both
source anchors, rebuilds both ordinary fixtures, checks stripped products and
the DSO, then runs the deterministic, gated, failure, loader and byte checks.
The prior accepted shader files and expected logs came from verified receipt
1c0ecea2-1128-48e2-ad91-065fce8a468d. prior.sha256 identifies its archive.
The established rendering readback oracle hashes to b74c48a8da072dcd235efbcb06b2fe64f6f9ce588957e3b67d7fa7d1a5465e44.
The original compiler-manager fixture checksum remains unavailable.

For the exact profile and instrumentation commands, use the completed replay
directory and the extracted packet, substituting their absolute paths below.

```bash
export ROOT=/path/to/replay E=/path/to/replay/logs OUT=/path/to/replay/integrated
packet=/path/to/extracted/packet
source "$packet/host.env"
cd "$ROOT/src"
bash "$packet/profile.sh"
bash "$packet/instrument.sh"
bash "$packet/san-external.sh"
bash "$packet/san-controls.sh"
```

The instrumentation scripts each return nonzero when any launched lane fails.
Run them individually to collect their independent per-process statuses.
The link maps name the pinned runtime objects and sanitizer libraries.
The application submits from one host thread. Driver and validation internals
are external to the instrumented Tower code. The code, documentation and
journal are the deliverable. The archive bundles the raw evidence separately.
