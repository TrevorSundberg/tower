# Slot 11 Win64 clear-only qualification

The shipping clear.exe from Tower `5367d7ef4c419f5059cbb4345f7737b383d9c6c5` exited 0 on a physical Quadro RTX 6000 under Wine 8.0 on Linux. The guide's two loader lines appeared, the fence signaled, the warning/error count was zero and the entire 32-byte destination matched. Assignment `33e91d72-d914-47f7-95cd-14bd71608470` was a read-only qualification. The shared checkout remained at `62323bbe30d9674495563e7396a5f8bc22745151`, one existing commit ahead. Native Windows/WDDM is an open platform check.

## Inputs and reproducibility

The supplied 20 KiB uncompressed tar stream contains guide.bundle, clear.bundle and guarded.bin. The compressed attachment matched SHA-256 `6b42ab68f3e7fe99919e9ee54af2f52683d979765ef2695c22a515a733cdcd96`. The first extraction command used unavailable jq and stopped at the digest check. The repeat decoded the same attached bytes using sed and base64 and passed. The earlier strict temporary checkout had been removed. From the retained c04f0ec8 reader, the verified strict bundle in 15badd3b restored `2ad020075a83d6b7cbb899c89317adf9b8bc12b0`. In each preparation, git bundle verify preceded git fetch from refs/heads/main for guide `a268464ad5bbd37ead47d98bfe7126f2ab397b29` and clear `5367d7ef4c419f5059cbb4345f7737b383d9c6c5`. The clear revision's git archive supplied bootstrap/linux-x64 and scaffolding. See git.log, baseline/compare.log and replay/git.log.

The 15badd3b packet passed its file manifest. Its checksummed a89a3de3 recovery supplied the same Vulkan loader import library and MinGW link inputs. build/link-inputs.tar.gz contains the original checked files. All builds used the distributed Linux x64 bootstrap and its resource manifest, LLVM 19.1.7, one compiler job, ordinary GNU Win64 Tower startup and the checked-in counted_win64/build.sh NEW_OUTPUT --clear. Each of two independent preparations built into two new output directories. All four builds matched build/expected.sha256. The first build's DLL and import library also compared byte-for-byte to the 15badd3b release.

| Artifact | SHA-256 |
| --- | --- |
| clear.exe | d3feb2fff26fe5deaa98f7c6a5cb61244493a66392ccd455d01cba694891dab5 |
| tower_graphics.dll | 8fc64f24fd5491d129494dc6645be46680b87067e2288ac45f3614f242096ed7 |
| tower_graphics.lib | 2d56f882882f90a67ae8a063899841b0968dc6d35476967eaf1fa53b5d0d945c |
| 32-byte destination | 19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374 |

The following commands replay from an extracted packet on the prepared slot. The replay needs the existing host SDK, debugger, GPU, and retained Tower object store at the paths in commands/replay.sh. Build records include linker arguments, depfiles, PE imports, DLL exports, link map, disassembly and binaries. All Wine invocations ran serially. Host inventory records a Xeon E5-2699 v4, 88 logical CPUs and a 10.56-CPU cgroup quota. No hardware timing comparison was made.

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
bash commands/replay.sh /tmp/rgba4fbc/git "$(mktemp -d)/trial"
```

## Direct PE runs

The exact published command ran from each build's clear.exe directory with the adjacent release DLL. The counted guide supplied the implicit manifest with the disable variable, an empty explicit layer search path and the sync validation setting. The ICD was /etc/vulkan/icd.d/nvidia_icd.json. The device reported index 0, discrete hardware, ID 10de:1e78, Vulkan 1.4.351, driver 615.71.10 and UUID 26f60f6cead65faf0253a959b2e93a2d. nvidia-smi identified PCI 00000000:89:00.0. The loader identified libGLX_nvidia.so.0. Wine prefix initialization printed OLE, wineusb and missing syswow64 helper messages, retained in clear.loader. The clear process and guide checks exited 0.

```bash
TOWER_CLEAR_EXTERNAL_LAYER=1 VK_LOADER_DEBUG=layer wine64 ./clear.exe >clear.log 2>clear.loader
```

one/clear.log contains the original CRLF stream. After removing only terminal CR, the exact line checks passed for `fence signaled`, `validation_warnings_errors=0` and the final oracle. Adding CR back reproduced the original bytes. The host log independently reported both `Insert instance layer "VK_LAYER_KHRONOS_validation"` and `Inserted device layer "VK_LAYER_KHRONOS_validation"`. The app printed `external validation requested; layer_status=unverified` as specified.

| Direct route | Guest exit | Observed |
| --- | ---: | --- |
| External mode 1 with implicit host layer | 0 | Both layer insertions, successful completion and matching bytes |
| Unset opt-in | 1 | Explicit guest instance request returned VkResult=-6. CreateInstance was the sole guest Vulkan call. |
| Invalid opt-in 0 | 2 | TOWER_CLEAR_EXTERNAL_LAYER must be 1 when set. No guest Vulkan calls. |
| Mode 1 with implicit host layer disabled | 0 | Neither insertion appeared. Stdout including the guarded bytes matched the enabled run. |

Each direct case has raw streams and guest statuses. The route harness checked the expected exits and returned 0. one and two record the first preparation. replay/one and replay/two record the fresh prefix runs. WINEDEBUG=+vulkan,+loaddll was applied in separate runs to enumerate guest calls and loaded modules. replay-comparison.log records cross-preparation comparisons.

## Debugger companions

All observers started the identical shipping PE and DLL. The direct runs above had no debugger attached. case-0 observed the unmodified operation. case-1 and case-2 altered only the returned format result in their respective processes. case-3 restricted family 0's returned flags to graphics alone. native followed the guest and NVIDIA device procedures in a separate success run. Each debugger wrapper returned 0. Inferior exits in case order were 0, 1, 1, 0. The native observer's inferior exited 0 as well. The raw argv, guest status, wrapper status, output and loader streams are in observe and replay/observe.

* The selected guest physical handle received one RGBA8_UNORM (37), 2D, optimal query for color attachment and transfer source (usage 17), flags 0. The same preflight traversed the host loader, Khronos and NVIDIA. The actual driver reported extent 32768 × 32768 × 1 and sample mask 0xf. During successful image creation a second, internal ICD query returned to an address in the Khronos layer mapping. There was one application query. The refusal runs each had just the preflight at the ICD.
* Family 0 advertised flags 0xf and 16 queues. Restricting it to graphics alone still completed. Case 0 observed guest queue 0xfa07d8 from family 0, index 0, at both the SDK call and Wine submit. At the driver, the queue returned for 0/0 and the queue submitted exactly once were both 0xab669f70. One acquired command and the created fence were passed through. In the native companion the guest fence 0x80000000008 and ICD fence 0x7f11d5a0 were each matched from creation through submission and a successful wait before staging map. Both maps contained four copies of 112233ff.
* The live import address table equaled the adjacent DLL's named export addresses. The observer stopped at all seven exports during the success path. In call order these were tower_vk_create_image_v1 (11), tower_vk_plan_image_allocation_v1 (13), tower_vk_allocate_memory_v1 (14), tower_vk_bind_image_memory_zero_v1 (15), tower_vk_create_bound_image_view_v1 (10), tower_vk_queue_submit_one_v1 (1) and tower_vk_destroy_retired_image_v1 (16). Import hints, export ordinals, resolved addresses, arguments and return sites are retained.
* After fence, pool, staging buffer and memory, view, image and image memory, device, messenger and instance retirement, the observer stopped at the application's final comparison. It checked the live destination descriptor and dumped all 32 bytes. Offsets 4–11 and 16–23 held the two active rows. The leading 4, inter-row 4 and trailing 8 bytes stayed A5. Binary cmp against inputs/guarded.bin passed for the direct stdout decode and the post-retirement memory dumps, in both preparations.
* The short-extent companion delivered width 1 after the genuine successful hardware query and printed `Unsupported RGBA8 extent/sample count`. The error companion clobbered all 32 bytes of the response, including large extents and a sample mask containing bit 0, and delivered signed −11. It printed `vkGetPhysicalDeviceImageFormatProperties` and `VkResult=-11`. Both released their own messenger and instance, reported zero callbacks and exited 1 before feature/family queries, device creation, submission or mapping.

## Existing comparisons and scope

The committed slot 12 journal at 5367d7ef records a native Linux ELF success on RTX 3090 and a Wine PE success on llvmpipe. The clear PE identity, guide diagnostics and 32-byte oracle agree with those records. baseline/slot12-journal.diff preserves the published evidence. The separate full 4cd0dfc3 archive, identified in the assignment as 0aa4e5c0c89ba8c586fd69308e566e4106d7c938cae28d3b9e71ed00767f539b, was not among the attachment's three files or the local evidence receipts. Its whole-file digest was not independently verified here.

The CPU row and oracle modules matched 3dd5f11fabb4b08cce2a12f2ef8109a277b35380, whose parent is a580e70af42e67d5309c4121737fa9e21652a9dd. The clear PE's CPU controls matched the checked Linux CPU transcript. The guarded binary matched the corresponding 32 bytes at offset 24 in the independent checked Win64 counted baseline. The recorded Draw reference is 36f61b4b312e41846742985bab4884f99f2c62ed. Counted execution and the strict profile refusal remain recorded under 15badd3b. Source, API, compiler and GPU allocation changes were unnecessary.
