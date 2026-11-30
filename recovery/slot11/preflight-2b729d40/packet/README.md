# Host 11 Win64 image-format preflight qualification

Assignment `2b729d40-a8cc-4f8e-881c-f67d3f77f538`. Tower source
`cc43665c708e23ccb52da7181ff6cb2f15ad62ea` is based on the reviewed
Win64 release `a639a49e0c9709117d990331361a8801ee41746a`. The bundle
advertises the job ref and HEAD and requires only that base in the reader.
The Tower-only contract at `7e2683c248404957a7e6caaced23f74ba95e839a`
pins Draw `b15f6edd305d2234362f3ca863656f2a7487e21e`. See contract.md,
sources.txt and the final source journal entry. The original compiler base
predates rendering's CPU fixture. sources.txt verifies the two successor
blobs at 3dd5f11f against the release tree.

From this extracted directory on a Linux NVIDIA worker with this
Wine/MinGW/LLVM SDK, use a new absolute D and an existing read-only Tower
checkout that has the Win64 release base.

```sh
sha256sum --quiet -c SHA256SUMS
D="$(mktemp -d)/run" TOWER_CHECKOUT=/path/to/tower \
  PREPARED_SDK=/path/to/sdk bash replay.sh
```

A local checkout supplies prerequisite objects. The replay uses a separate
checkout, private Wine prefix and temporary X display. Disk use is about
1 GiB per replay. The SDK package versions, Vulkan header, Linux bootstrap,
Wine interpreter, loader, validation layer, PCI device and driver identity
are pinned in sdk-packages.txt and results/original/identity.phase.

- inputs/ contains the actual eleven-entry release pair, existing raw-SDK and
  release-linked executables, the frozen caller, SDK, shader and runtime COFF
  inputs, complete archived capture, and independent Tower verifier. The first
  freeze manifest was made before source changes. inputs.sha256 also covers
  the later sanitizer scheduler, runtime and guest-layer probe.
- scripts/build.sh shows the Win64 compile and links. The new fixture only
  redirects the frozen GPU object's source format/create references. On each
  accepted request the original external C path imports create and bound view
  from the real release. Target images retain their original SDK handling.
  The new SDK reference and the external DLL consumer are separate COFFs.
- products/contract/ contains the link-only definition, import library, full
  external C capture PE and recording PE. The release DLL/link table is in
  inputs/ and results/original/release.pe. The full future PE imports
  8–12 by name. Check pending.link and pending.exit for the actual failed
  release link and client.asm for the AMD64 relocation. No provider exists
  on the two assigned refs. Running these two PEs with the new provider
  remains a release obligation.
- scripts/check.sh runs the actual optimized and trapping-UBSan PEs. The
  frozen release applications, both SDK builds and every timing repetition reproduced the
  full 27,542,768-byte guarded stream. products/observed.raw.gz is the new
  Win64 SDK readback. Verify it using the commands below.
- results/original/ contains command traces (*.phase), stdout (*.log),
  stderr (*.err), numeric exit files, wall/user/system seconds and peak KiB
  (*.time), PE tables and link maps. query-rows-sdk.txt has all five actual
  properties and capacity decisions. record-sdk.log contains all 28 return
  rows. counts.txt counts the Vulkan events from the hardware and rejection
  traces. The recording harness checks the borrowed descriptor graph and
  untouched outputs after each signed nonzero result.
- scripts/native.sh exercises the instrumented SDK and recording boundary
  under native Linux ASan/leak and TSan with four pthreads. The PE itself was
  tested with trapping UBSan. The failed Win64 sanitizer probes, native TSan
  startup failures, explicit guest-layer failure and early bring-up errors
  are retained separately. The tests execute no physical Windows driver.
- The shipping Draw application, its own create and view replay, the eventual
  portable provider and its real ordinal-12 link and timing remain open.

```sh
gzip -dc products/observed.raw.gz > observed.raw
inputs/verify_capture observed.raw
gzip -dc inputs/linked-capture.gz | cmp - observed.raw
sha256sum observed.raw
```

Expect an exit of zero and SHA-256
`5b950be5050057096468fe29f087c5a3a5186d8de1910b174f5ba233ba44c811`.
With the real provider, compare the candidate header's C signature,
relink the two contract PEs with its released import library, verify all
twelve names/ordinals and the DLL's loader imports, and replay the frozen
28 rows, both zero-width diagnostics, hardware capture, previous client
compatibility and paired costs. The retained SDK results qualify the control.
The first fresh replay received a self-referential SDK path and failed before running the frozen PEs. The final replay validates the SDK location before setup. With the prepared SDK path, all six replay phases exited zero and all 15 pinned products, recording rows, event counts and full capture matched.
