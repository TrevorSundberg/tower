# Win64 ordinal 10 release candidate

The local tip in revision.txt adds the published bound-image view provider to
the nine-entry Win64 DLL. The source bundle requires only the current public
ordinal-nine snapshot 8c6f9fe63ba685575fe301183866f7e182f218af. It carries the
guarded baseline and two focused integration commits. The final rebase put
the baseline on 8c6f9fe6. Its checks are unchanged from the original worker
commit 4d8673d7. inputs/baseline.tar.gz preserves the complete original
packet byte for byte, including that commit's bundle. The post-rebase source
tree matched the pre-rebase tested tree exactly.

The portable source and public header are the Git blobs from tested
69d838e7d638812b71ef02a5bb06dd5662ed4059 and published
6b39d552b312a4d79436b49337cf3fff20b9b5cc. The Win64 branch retains its
existing queue/clear code and moves only VkImageViewCreateTag between its
shared ABI and clear modules. The nine previous ordinals match the original
PE table. The ten-entry DLL adds only vkCreateImageView to its loader imports.
The clean native object built on slot 11 matches slot 12's released object.

## Reproduce on the prepared slot 11 host

Extract this archive to a new directory. From its root run the following.

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
D=$(mktemp -d)/run PREPARED_SDK=/tmp/finish-cce07bd9/sdk \
TOWER_READER=git@kinmen-9a6f54f775076522-reader:TrevorSundberg/tower.git \
bash ./replay.sh
```

The script fetches exact revisions, verifies the bundle's prerequisite,
checks the provider bytes, verifies both manifests, loads the original
nine-entry DLL for the pre-change executions and rebuilds the ten-entry
release via build_graphics_dll.sh --with-consumer. The remaining phases
check normal and direct COFF links, the simulated driver, real Vulkan,
old clients, guarded bytes, native instrumentation and locked products.
results/clean.log records that run.
See scripts/build.sh and scripts/check.sh for the complete individual
compile, link, Wine and verifier commands. Run only one device suite at a time.

## Evidence

* products/ holds the release DLL, public header, import library, provider
  COFF, map, external SDK executable, linked PE and guarded hardware stream.
  products.sha256 locks deterministic replay outputs relative to the build's
  e directory. inputs.sha256 covers the preserved baseline and unchanged old
  clients from reviewed ordinal-eight/nine jobs.
* release.pe, dependencies.txt and exports.txt are from the real DLL.
  gpu-linked.exe.pe and double-linked-cases.exe.pe identify the real imports
  in the consumer PEs. The 744-byte COFF references vkCreateImageView once.
  The plain direct-object test and import-library test agree with the
  independent SDK test in all 27 recording rows. Their sole loader callback
  checks every field and the private slot. Status −1 and −2 were injected.
* The real device was the Vulkan-selected Quadro RTX 6000, UUID
  26f60f6cead65faf0253a959b2e93a2d, API 1.4.351, driver 615.71.10, on Wine 8.
  device-linked.txt lists the same device/image pair with type 1 and type 5
  and the identical full range on each bitmap. The five sampled views cover
  16 subresources. Ten source views, including the five extra type/range
  probes, survived through retirement. Device output, Wine loader and Vulkan
  traces, reconstructed handles, lifetime audit, independent atlas verifier
  and rejection of an early destruction appear under results/.
* Guarded capture, 27,542,768 bytes, SHA-256
  5b950be5050057096468fe29f087c5a3a5186d8de1910b174f5ba233ba44c811.
  Every transfer byte, all 256 sampled texels, 240 guard bytes and EOF
  matched. All six timed captures matched the accepted functional stream.
* The optimized runs used one caller, one queue, identical input and
  capture objects, the same DLL, a warm Wine prefix and host synchronization
  validation. Three runs per path, alternating order. Results name wall,
  user, system seconds, peak process RSS KiB and exit in .time files.
  Per-call ticks and frequency are in cost-*.log. Median of 30 calls was
  12.4 µs SDK and 12.7 µs external in the first suite. These validated
  device timings do not resolve the cost of crossing the DLL boundary.
* ASan with leak detection and TSan each completed 432 native recording
  calls with the Tower body and C caller/double instrumented. The ASan
  and TSan assembly, runtime dependencies, maps and individual launch logs
  distinguish pre-main TSan address-layout failures from completed tests.
  Win64 trapping UBSan covered the C test boundary. The installed SDK lacks
  Win64 ASan libraries and its Clang rejects Win64 TSan. The release DLL and
  driver were uninstrumented. The guest validation-layer request still
  returns −6, while the host inserted Khronos synchronization validation.
* The Win64 result belongs to this synthetic external C caller. Physical
  Windows and Draw's shipping application remain separate open checks.
  The original Draw contract identifies bd203f60 as the caller revision.
