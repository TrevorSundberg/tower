# Host 12 Linux Vulkan library, fifteen exports

Job `b8b88b52-ea22-4141-b4cf-1c498c4e93b1`, based on published
`rendering/linux-vulkan-library-89f3c727` at
`7aab14d463c09ddcce739c83bfd062056ef74200`. Tested review HEAD is
`c5e3df6b2274cd0776bfe418710db1bc59f00364`. Both bundle heads name
that commit. The bounded prerequisite is the packaging parent. The
three local commits are in `commits`. The original checkout's opening
pull stopped on its existing readback_v1.md edit. A separate main in a
private repository used the requested parent. Its final pull reported
up to date. Publication belongs to the manager.

## Inputs and release

* `release/libtower_graphics.so` is 15,352 bytes, SHA-256
  `1296b5b49762c4807d343c69afda5bfca52ee35621d86c0142b27e8bed2e2104`.
  `release` holds its SDK headers, new unit and checked executables.
  The retained thirteen-entry ELF has SHA-256
  `6816c2282148a963f832409a8a2553663e48d7fc748b3f6a7877c59d97e40bca`.
* `provider.blobs` identifies the files imported verbatim from
  `397a659f4e1cfedf9d44dd96eeee61c477f52284`, device work at
  `69c3209ec4a4138f1a969228dec0a2d4fea86f37`. The unit reproduced
  `17c7069d583de69b154c899e077a0b4caea8d94c8a41cc4457f1045cd9f03584`
  and the header reproduced `aa3a711505a5c81f33e58fa8f0c0ec837802deaf7630e58fb758db33cbff6ce0`.
* `prior-archives.sha256` identifies the release-13, standalone memory and
  release-12 fixture packets. Their previous internal manifests passed.
  `release.sha256` verifies each retained file under `thirteen`.
  `fixture-all.sha256` verifies every fixture, including the independent
  guarded captures and checksummed SDK probes. The device source archive
  is `git archive b68b1835c9c24171222eab85a695a77835c23e54 scaffolding | gzip -n`.
  `results/oracle.blobs` and `results/oracle.sha256` verify the prior
  guarded 2×2 CPU row-copy source on the a580e70a lineage at 3dd5f11f.
* `results/elf` contains actual symbols, map, object/ELF digests and unit
  disassembly. `thirteen` in that directory is the old symbol list and
  `exports` is the complete new one. The imported delta is
  vkAllocateMemory and vkBindImageMemory. ELF SONAME is libtower_graphics.so
  and DT_NEEDED contains only libvulkan.so.1. Draw's thirteen-entry
  application receipt is present in the packaging guide at the review
  revision. No Draw source or compiler changes were made.

## Reproduction on the pinned host

Set P to the **absolute** path of this unpacked packet. The pinned SDK paths
and Vulkan configuration are in host.env. In a directory containing
neither review-src nor replay-work, with an authorized Tower reader, run

```bash
(cd "$P" && sha256sum --quiet -c SHA256SUMS)
git init -q -b main review-src
git -C review-src fetch --no-tags "$TOWER_READER" refs/heads/rendering/linux-vulkan-library-89f3c727
git -C review-src merge --ff-only 7aab14d463c09ddcce739c83bfd062056ef74200
id=b8b88b52-ea22-4141-b4cf-1c498c4e93b1
git -C review-src bundle verify "$P/$id.bundle"
git -C review-src fetch "$P/$id.bundle" "refs/jobs/$id/review:refs/jobs/$id/review"
git -C review-src merge --ff-only "refs/jobs/$id/review"
bash "$P/replay.sh" "$PWD/review-src" "$PWD/replay-work" ordinary
```

The clean verification used `smoke` for the final argument. It verifies
the standalone-object digest, release ELF, old executables, all six SDK
bindings and one full shared hardware capture. Ordinary also repeats
both device routes, three timed samples, legacy device replay and both
injections per route. `build.sh` records the compile and exact incremental
link with the eleven prior objects. The initial build used git archive
directly. The replay uses that archived source tree. The source builder in
the packaging guide was also run normally and compared byte-for-byte.
`results/production/build.log` includes its full linker command.

For sanitizer reproduction, after either ordinary or smoke, run with the
same absolute P, SRC and WORK. The ordinary replay above produces the
inputs. Run each command separately to preserve failure statuses.

```bash
export SRC="$PWD/review-src" WORK="$PWD/replay-work"
bash "$P/instrument.sh"
bash "$P/san_run.sh" address cpu
bash "$P/san_run.sh" thread cpu
bash "$P/san_run.sh" address gpu
bash "$P/san_run.sh" address leaks
bash "$P/core_validation.sh"
bash "$P/san_run.sh" thread gpu
```

For the raw control, `bash "$P/raw_sanitizer.sh" MODE LANE` uses the same
five mode/lane combinations with the raw memory SDK caller and release 13.

## Checks and outcomes

The C main in linux_checks/memory_sdk_client.c calls all six functions.
Its ELF bindings and six undefined SDK symbols are in results/sdk.
Device opening and validation use the existing Tower fixture. This
separate hardware call charged 512 bytes at type 1 and released it.
The five-image executable also binds all six operations through its SDK
call sites. Both executed on discrete RTX 3090, UUID
cd3d9791fe794e0b3ec29fc16b74d31c, Vulkan 1.3.289, driver 565.57.01,
graphics family/queue 0/0, synchronization2 enabled. Khronos validation
1.3.239 reported zero warnings/errors on the ordinary runs.

| Check | Observed process status |
| --- | --- |
| Production build, external C/device, clean replay | 0 |
| Four retained CPU binaries plus the release-13 GPU binary on release 15 | 0 each |
| New client linked with 13 | 1, both missing names in results/compat/negative-link.log |
| Eager load with 13 | 127, undefined tower_vk_bind_image_memory_zero_v1 |
| Raw and shared CPU recorders, one and four pthreads | 0 per sample |
| Raw and shared GPU capture, trace warmup plus three samples per arm | 0 per process |
| First source allocation or bind injected with −2, each arm | 1 each, release verifier passed |
| Raw and shared ASan/LSan/fatal UBSan or TSan CPU | 0, four owners × six cases |
| Raw and shared ASan GPU, sync validation, detect_leaks=0 | 0, guarded pixels and retirement passed |
| Raw and shared GPU sync validation and leak detection | 1, 4,187 bytes in 15 allocations per arm |
| Shared core validation and leak detection | 0, guarded pixels and retirement passed |
| Raw and shared GPU TSan | 139 for five restricted-personality starts each, then nested sanitizer SEGV, 66 |

See results/*/*.exit, results/*/exit and the per-sanitizer attempts for
raw statuses. Top-level results/*.exit record the enclosing checks.
The four old CPU binaries reproduced stored stdout and together resolved
all thirteen older public symbols. results/compat/old-bound lists them.
The legacy device executable, captures, bind logs and maps retain their
separate identities. Sanitizer scope, timings and limitations are in
the journal at the review revision.

The CPU recorder checked the original descriptor and pNext, size 16,384
and 4,294,983,680 bytes, type index 31 and null allocator. Its driver
overwrote the private output even on nonzero results. Guard words and the
public slot survived allocation failure. The successful handle and full
charge preceded bind with offset zero. results/combined-1/cpu.log
reports A on allocation errors −2
and +1, AB on bind errors −2 and −7, and ABVCvif on both successes.

On hardware all five source allocations and binds returned real success.
The sizes were 25,165,824, 569,856, 569,856, 1,572,864 and 32,768 bytes
at type 1. The raw and shared trace directories include the original
descriptors, handles, charge at bind, guarded captures, matching upload
descriptors, sampled reads, completed queues and 189 lifetime events.
Both routes matched the raw SDK and standalone reference captures across
all 103,158,144 bytes. The common SHA-256 is
`140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b`.
To compare again from the packet directory, use Bash

```bash
cmp <(gzip -dc fixture/raw.bin.gz) <(gzip -dc results/raw-trace/guarded.bin.gz)
cmp <(gzip -dc fixture/standalone.bin.gz) <(gzip -dc results/combined-trace/guarded.bin.gz)
cmp results/raw-trace/lifetime results/combined-trace/lifetime
cmp results/combined-trace/owner results/combined-trace/driver
```

The two injected stages run before forwarding the named Vulkan operation.
Each process stopped before view or upload, then released the staging
resources and destroyed the source image. At failed allocation the free
slot was null. At failed bind the first real allocation had succeeded and
the caller freed its acquired memory handle. Each cleanup verifier matched
the original device and consumed the entire event sequence. Genuine OOM
and device loss were unobserved. The sync-validation leak stacks end in
unknown modules. GPU TSan did not complete. No shipping Draw run is
claimed for this build.
