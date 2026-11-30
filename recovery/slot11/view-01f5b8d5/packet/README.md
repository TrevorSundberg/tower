# Slot 11 · bound OSD view control

Assignment 01f5b8d5-c2f6-4a88-b80c-a248fd127cea, Wine 8 on Quadro RTX 6000.
The bundle carries one local commit on the reviewed nine-export release.
The repository journal in that commit records the observations and costs.
No tenth provider, substitute import library, or Draw checkout is included.

| Input or output | Revision / SHA-256 |
| --- | --- |
| Tower Win64 release | 3b739bb61e6cfb5caa2c037bee1a6ae3ee11ca46 |
| Draw-acknowledged Tower contract | 0c38f209d80679279ad4696953513e90387536bc |
| Draw source identified in that contract | bd203f60b00954acd3b0405720e40a24e94ef430 |
| Win64 caller and controls | 4d8673d70c35dcf7c9fa5d3e2afe6936633adeec |
| Guarded capture, 27,542,768 bytes | 5b950be5050057096468fe29f087c5a3a5186d8de1910b174f5ba233ba44c811 |
| Nine-export DLL | 2cfb10fa35320531c01d3d8b5a042a6aba771a1c4749fad417e3aed096bef05e |
| Nine-export import library | a5a2c26c8adb72307ae810299695105382750b7693118df4fa037aecbf9d22b5 |
| SDK control COFF | 38bd27a1ae7bc53feb3d0f138fb8677d917036f6d67fd1fc79c668e1d1bf0a24 |
| Independently compiled DLL caller COFF | 938562f875a1405398042ded382482f3c5a7e2461c5ab6254b3d30552cff9bc4 |

## Reproduce on the prepared worker

Extract into a new directory and run from its root. D must be unused. The
reader fetches the published base snapshot and the bundle supplies its child.

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
D=$(mktemp -d)/run PREPARED_SDK=/tmp/finish-cce07bd9/sdk \
TOWER_READER=git@kinmen-9a6f54f775076522-reader:TrevorSundberg/tower.git \
bash ./replay.sh
```

The release pair, prior GPU executable, existing region caller and capture
come from the reviewed 6b525080 packet. The SDK, recorder COFF, Tower GPU
fixture, readback verifier and setup files are inherited from the checksummed
9821d998 and 6cd74574 packets. inputs.sha256 locks the selected files.
refs.txt, contract.md, host.txt and packages.txt identify the read refs,
prototype, hardware, CPU limit, SDK and loader. results/clean.log records
the fresh checkout, the five completed phases and the 15 locked products.
The first replay invocation resolved an empty SDK path. A subsequent local
partial Git reader failed packing a missing blob. The direct authorized reader
fetched the complete nine-entry snapshot at depth one. Both failures are
retained under results/.

## What ran

* device-raw and device-ubsan used the builtin Wine Vulkan loader, host
  Khronos synchronization validation and the real device. Their .err files
  contain the loader and Vulkan trace. The release and instrumented C
  boundaries checked all five sampled views and three additional view
  creations. The two additional bitmap array views and font slice were
  created and retired. The five original views were used for sampling.
  All six timed GPU runs passed the fixture checks. Each timed
  stream was compared in full with the accepted hardware stream.
* record-raw and record-ubsan used a separate recording vulkan-1.dll. Their
  24 rows check the full SDK descriptor and result for each input. Device
  execution produced successes. The signed failures −1 and −2 belong to the
  double. The lifetime audit joins app handles to Wine trace handles. A
  trace with an early destruction fails. Native sanitizer outcomes and each
  failed TSan startup are preserved per run. The prior and current checks
  of explicit guest validation returned −6. Win64 trapping UBSan covered
  the C boundary. Win64 ASan and TSan toolchain diagnostics are retained.
* The reviewed nine-entry PE still imports ordinals 8 and 9 for recording
  and regions. The hardware control calls the loader directly for each
  tested view. pending.link shows the sole unresolved production entry
  when the external caller replaces that object at link time.
* cost-raw-{1,2,3}.log records eight QPC intervals per run, with frequency.
  Corresponding .time files give wall/user/system seconds, peak RSS KiB
  and process status. The old nine-entry capture's three runs are named
  cost-prior-*. They omit the three extra view probes. A raw-versus-linked
  view comparison needs the reviewed provider and identical probes.

## Integration after the reviewed portable source arrives

First build the ten-entry DLL and import library from the published Tower
source. Use the production build's Vulkan import list plus vkCreateImageView.
Check the release PE export directory against inputs/exports.txt and ordinal
10 tower_vk_create_bound_image_view_v1. In a fresh replay output, the
following builds both external clients from the same caller and frozen
objects. Set NEW to the ten-entry release directory and HEADER to the
absolute reviewed header path. These are pending link instructions.

```bash
export P=$PWD D=/absolute/path/to/replay-output
source "$P/scripts/env.sh"
source "$E/package-env.sh"
cd "$E/bin"
I="$P/inputs"
cc=(clang --target=x86_64-w64-windows-gnu --sysroot="$MINGW_SYSROOT" -idirafter "$VULKAN_INCLUDE" -std=c11 -O2 -Wall -Wextra -Werror)
ld=(-fuse-ld=lld -L"$G" -Wl,--no-insert-timestamp)
mkdir -p candidate/{raw,linked,double}
cp "$NEW/tower_graphics.dll" candidate/linked/
cp "$NEW/tower_graphics.dll" candidate/raw/
cp "$NEW/tower_graphics.dll" candidate/double/
cp gpu-raw.exe candidate/raw/check.exe
cp double/raw/vulkan-1.dll candidate/double/
"${cc[@]}" "-DTOWER_REVIEWED_VIEW_HEADER=\"$HEADER\"" -c "$V/osd_checks/view_client.c" -o candidate/client.obj
"${cc[@]}" "${ld[@]}" gpu.obj view_gpu-raw.obj candidate/client.obj "$I/sample.obj" \
  "$I/caller-release.obj" "$I/linked.obj" "$I/raw_finish.obj" "$I/winrt.o" \
  "$NEW/tower_graphics.lib" "$I/vulkan-1.lib" "$G/libatomic.a" -o candidate/linked/check.exe
"${cc[@]}" "${ld[@]}" view_cases-raw.obj candidate/client.obj "$NEW/tower_graphics.lib" \
  double/raw/driver.lib -o candidate/double/cases.exe
llvm-readobj --coff-imports candidate/linked/check.exe candidate/double/cases.exe
llvm-readobj --coff-imports --coff-exports "$NEW/tower_graphics.dll"
```

Run the two candidate PEs with the corresponding loader settings in
scripts/check.sh. Compare the recording rows to results/clean/record-raw.log
and the device bytes to products/observed.raw.gz after decompression. Check
primaries, queue completion, full handle retirement and validation as in
scripts/audit.sh. Time candidate/raw/check.exe and candidate/linked/check.exe
with the same new DLL and interleaved order. Measure the optimized lane after
the pixel and guard checks pass. The original packet exercises neither this
future link nor ordinal 10 on hardware.
