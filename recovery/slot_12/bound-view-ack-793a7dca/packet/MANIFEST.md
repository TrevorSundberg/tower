# Bound image view v1 · Draw ACK and Linux confirmation

Job 793a7dca-648d-45bb-a52f-eb64469b3796. Draw reported independently
fetching and acknowledging draw-tower-bound-image-view/v1 at Tower
37eb17b43c6c8c152c43fd429b9f3cfee54af2d9 against its own source
bd203f60b00954acd3b0405720e40a24e94ef430. Host 12 inspected the
contract in the authorized Tower repository. ack/ contains the contract
text, its commit record, tree listing and blob ID. The ACK was relayed by
the rendering manager. Draw application adoption remains with Draw.

The final bundle requires a6123328915031e5c66ee94743afd3e2611aea76;
HEAD and refs/tags/793a7dca-648d-45bb-a52f-eb64469b3796 both resolve
to 10f14da4b5a3c6af906207808f2b3e5acd52ee7d. This receipt commit
updates two documentation files. The executable build source remains
69d838e7d638812b71ef02a5bb06dd5662ed4059. The prior implementation
archive (cfbc5f044, SHA-256
20455054e99bd8c10307b774f0590a5afe428f4acdc31563f2820d7b5d060b99)
and its base-bounded bundle remain available under their revision names.

## Checks run for this receipt

Clang 19 compiled the C declaration extracted verbatim from the pinned
contract alongside bound_image_view.h under the Vulkan SDK with -Werror.
The raw SDK and C-linked Tower provider then each made four calls to the
same recording loader. Each lane used the same mock device, image, format,
range, and caller output slot across calls. For each of success and device
OOM, switching only the explicit input type produced 2D or 2D_ARRAY with
the identical COLOR, two-mip, one-layer range. Both mapped all components
to identity, selected a null allocator and called the loader once through
a private handle slot. The loader wrote its handle before returning in
every case. The caller saw its slot filled only on success and received
the original signed -2 on failure. The raw and linked field/result records
matched for all four calls. ack/ holds the original 512 bytes per lane,
field files, symbol/link checks and maps.

A clean checkout from the final bundle passed the same test. The receipt
replay verified the exact tree, compared all non-Markdown files to the
implementation build-source commit, and checked the original library and
toolchain hashes. On host 12, from this extracted packet:

```bash
sha256sum --quiet -c SHA256SUMS
export LOCAL_TOWER=/tmp/draw-fields-1ef1efe6/replay/src
export REPLAY=$(mktemp -d)
bash ack/replay.sh
```

## Retained implementation evidence

implementation-replay/MANIFEST.md contains the object and library link
recipe, measured performance, instrumentation coverage, original command
lines and environment. Its replay.log and replay.exit belong to the
implementation tip cfbc5f044. clean/ and results/ contain those previously
completed evidence streams. Running the root replay.sh in a new empty
scratch directory reproduces the full implementation checks and ACK pair.

The implementation passed 36 cases in each of the raw SDK, shared-library
and direct-object lanes. The original RTX 3090 runs matched all 103158144
guarded bytes over 16 reads, confirmed five distinct surviving bindings
and exercised injected second-source OOM cleanup. The full GPU leak check
with synchronization validation reported 4187 bytes in 15 allocations,
and TSan could not start on this host. See implementation-replay/MANIFEST.md
for the completed address-only and no-sync controls. The receipt reused
these results; this turn ran only the declaration and paired CPU checks.
No application performance measurements apply to the documentation edit.
