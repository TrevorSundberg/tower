# Reviewed native Linux image lifecycle acceptance

Slot 12, assignment 54eb1dbf-88ea-4b15-8782-7b35a1c18cc3. Release result
passed using the unmodified image lifecycle declarations from the registered
Tower reader, reviewed tip e42a7e438536cab25e2e1248babfb32e507e92c6, code
9c3a7f7daf197860c90fa3a9207b6f05578331e9. The two blobs are recorded in
canonical-git and modules.sha256. The shipped filenames, directory and import
between them were preserved. The adaptation in this bundle changes test imports
to library.graphics.vulkan.image_lifecycle and image_lifecycle_types. All
owner/descriptor fields and typed output slots were compatible as written.

The named bundle advertises HEAD at 96620d2ca9e964c49d377383dca24490486f7327
over 6bf5d79d14e62c909e3e39b6bae85f26678d9862. It includes the preceding
62f9fdcf private CPU control implementation. The declarations remain owned by
slot 11's separate ref. It restored over the base and passed CPU_REPLAY.sh
from a clean checkout. The built DSO, separate and combined objects, CPU
executable and both sets of rows matched the qualification build byte for byte.
The separate application checkout uses its pinned compiler and the authoritative
SDK checkout's scaffolding/foundation.tower. See REPLAY.md for exact commands.
The shared main's pre-existing readback_v1.md edit blocked its pull. The
isolated review checkout rebased on the assigned acceptance ref. Publication
belongs to the manager; there were no pushes, Draw edits or worker changes.

## Ordinary object and CPU results

* Compiler SHA-256 7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896,
  Linux x86-64, default optimization, --library --jobs 1. Host LLVM/Clang
  19.1.7, GNU ld 2.40. sdk.sha256 and environment identify SDK headers, loader,
  runtime and bootstrap. modules.sha256 records both complete source hashes.
  application.blobs and the sdk-sample directory identify the tested callers.
  cpu/*.d retain ordered imports. first.d is the smallest changed-unit build.
* The ordinary combined object c678f7998e793651f76e841e77ca021caa58fe5dafd63de3fbf79db93f221138
  has seven ELF PLT32 calls. The image and memory units have three and four.
  The historical manual pipeline, re-run with these same public module blobs,
  yielded combined object f380cb12eed329d23698703a76b4a4341a28661f51d89977c65393186a5e338d.
  Their linkages and outputs were compared independently. The SDK's distinct
  sampled_image caller reproduced 821c82083c46a89a3eab87cb1a59d12fde06e55d2646b0b453f62e224dd1c52b.
* cpu/cpu.bindings records all seven bindings into the release DSO in the CPU
  executable. cpu/driver.bindings records the nine raw calls into its recording
  driver. cpu/*.relocations and cpu/*.slots contain the object/dynamic relocation
  evidence. All four negative diagnostics matched, including the old raw ABI
  vkDestroyImage conflict. The positive caller still declared its own raw extern.
  cpu/cases.rows, cpu/canary.rows, manual/cases.rows and frozen.rows matched
  (bf088f3e1212091cfe01ded4d861a2e93c2e20b3fd8f22edef8d0a22d0627226).
  Query failure preserved decision 19 at −11. The successful allocation and
  bind saw 4,294,983,680 bytes. The recording driver checked the exact original
  descriptor and pNext addresses. The SDK layout oracle compared all six public
  and private structures. inputs/control-cases.bin is the original private
  packet's raw CPU recording. The shipped module supplied all new positives.

## Hardware results

* Hardware device ELF 117744a74ae96fbb20ec1d3f0156cecb12c2a4500a9fdc400cb14c54d23cfe2a.
  Both linked C and Tower loaded the sixteen-entry 15,576-byte DSO
  2d924e642e1820a8651015802bf56c332215178db373709ee80a5f5d91be76bf.
  device-results/tower-trace/seven and bindings show preflight, create, plan,
  allocate, bind, create bound view and destroy retired image. Its
  loader.bindings file continues to the real libvulkan.so.1. Extra upload and
  region entries are from the retained external C transport. The separate raw
  retirement C executable used the fifteen-entry DSO in its released layout.
  All three routes ran in this assignment. device-inputs.sha256 identifies
  the exact executables and providers. The checkout, old packet and raw
  reference stayed unchanged.
* Selected discrete NVIDIA GeForce RTX 3090, PCI 0000:81:00.0, UUID
  cd3d9791fe794e0b3ec29fc16b74d31c, 10de:2204, Vulkan 1.3.289, driver
  565.57.01, physical index 0, queue/family 0/0 with synchronization2.
  device-results/{raw-c,c-trace,tower-trace} contain each direct trace,
  guarded bytes, validated fields, argv, lifetime and timing. Each matched
  all 103,158,144 guarded reference bytes with SHA-256
  140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b.
  All sixteen sample reads completed before the five view/image/memory
  retirements. The lifetime verifier checked 199 events per route on the
  original device. All three validation warning/error counts were zero.
  matched.txt also records independent byte comparisons against the earlier
  raw/linked and private C/Tower captures. The raw SDK reference is contained
  in the checksummed retirement packet, not regenerated by the new caller.
* Both linked arms returned 1 for the three hardware fault cases with zero
  pixels and the expected partial cleanup. Failed allocation left zero
  charged bytes. Failed bind preserved the acquired 25,165,824-byte charge
  through cleanup. The independent SDK client reported 512 live bytes before
  bind and zero after release. The 2×2 CPU/GPU oracle passed pitch 12,
  guards, 17/34/51/255, malformed argv, short-span/pitch and fence checks.
  oracle/ records the independent source and run. The synthetic owner only
  models three handles, byte count and completion. Draw's shipping 64-byte
  owner and end-to-end Draw execution are separate.
* Three matched warm fresh-process GPU samples took 2.056, 2.266, 2.269 s
  for linked C and 2.057, 2.017, 2.258 s for Tower. Every sample checked full
  output. The host was an EPYC 7282, 16 cores / 32 threads, affinity 0–31,
  15.36-CPU quota; one GPU queue. The CPU benchmark ran 160,000 cases per
  independent owner at widths 1 and 4. device-results/ includes wall ns,
  CPU user/system microseconds and peak KiB. profile/ contains the same-source
  ordinary/manual build trials and one-/four-owner CPU control, plus scripts.
  Source adaptations added no retained runtime state. Three samples describe
  the fixture; full-application speed and allocation attribution were unmeasured.
* Four CPU owners passed ASan/LSan, fatal C-layout UBSan and TSan. Ten CPU
  TSan personality refusals preceded its successful start. ASan with leak
  checking disabled passed GPU pixels and lifetime. With leak checking enabled,
  the same GPU binary exited 1 after completing and matching readback, with
  4,187 bytes in 15 allocations. GPU TSan had 22 personality refusals then a
  nested SEGV (exit 66) before producing pixels. Attribution and GPU race
  coverage remain open. Hook transcripts, link maps, stderr and exit statuses
  are in device-results/, address-links/, thread-links/ and diagnostics/.
  The DSO, frozen owner and vendor driver retained release instrumentation.

The full packet contains the retirement archive for device replay. The CPU
kit contains the runnable recipe, source bundle, manifest and frozen rows.
Both use the reviewed SDK ref; neither CPU path requires the GPU packet.
