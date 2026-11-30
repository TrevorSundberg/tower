# Same-window Vulkan image usage

Accepted on host 4 at 7f442a75d3dcb24e988ff556bb65100a4fc75423.
The source bundle includes the reviewed cdd191550ddd3edad468f6c10571768b3ccb9859
and requires Tower 56aef33715973a0c058d4f8e71d382bd9721640b. The first local
commit f63f4ddc666cb30767db316dcbae40ee42bb08b4 fixes selection and retirement.
The second integrates the usage-aware acquisition with mapped FIFO feedback,
tests and the hardware qualification. The rendering manager owns publication.
The worker mirror returned 56aef337 for main. The manager's 7f421589 release
tree remains to be reconciled there. The later 1e981e1b..a16c4ad5 window
decoration hunks passed git apply --check against this result.

| Recorder at first same-size switch | Caps queries | Creates | Acquires | Outcome |
| --- | ---: | ---: | ---: | --- |
| Reviewed cdd19155 | 1 | 1 | 2 | Exit 3, old handle reacquired |
| Integrated | 2 | 2 | 1 | Replacement before acquire, whole fixture exit 0 |

The production cold build reproduced all three SPIR-V modules and both oracle
executables. The revised production capture matched all 11,372,952 reference
bytes, including 12 guarded packets and 2,842,338 pixels across the two extents.
All eight retained WebGPU maps passed independently. Only the native Vulkan
window was rerun. Its 302 selected Vulkan records matched the original after
normalizing two host pointer fields. The extra bracketing trial produced this
trace on one window and the same capture bytes.

| Chain in switch.gfxr | Pixels | Usage | Clipped | Transform | Successful presents |
| ---: | --- | ---: | ---: | --- | ---: |
| 23 | 720×450 | 16 | 1 | identity | 1 ordinary |
| 31 | 720×450 | 17 | 0 | identity | 6 captured |
| 40 | 511×293 | 17 | 0 | identity | 6 captured, 1 ordinary |

The refusal cases preserved the live owner and skipped acquisition. Signed
out-of-date and -4 results, unusable output handles, partial image-view
ownership and destruction order passed. The Wayland recording exercised a
withheld callback, including capture clipping/transform checks and a 50 ms
SDL wait. Hardware capture used X11 :91. Live Wayland hide/reveal is covered
by the earlier a16c4ad5 run on its own source. Physical scanout remains open.

The current adapter was NVIDIA GeForce RTX 3060 Laptop GPU, UUID
ede38fa85d359c56d65f1daa39181f4c, driver 615.71.09. The original
was a desktop RTX 3060, UUID 4c27900576da6475d3ee6f88f8a0699a.
Kit compiler SHA-256 is 9de6c3853aba129927d9cb594e610bf7562d624f2f40fbc6994ba6273e3da2f3,
source a7d3db5df73ad5fc7784b69582c94fe00684d3f7, implementation
1ca69bf43e3fdc2688320f2bf6ce7f61657b95f2. See host.txt, identities.sha256,
stages/ and SHA256SUMS for target, executable, module and trace identities.

Median end-to-end wall times at one window client/one queue were 0.56 s
before and 0.57 s after (three processes each, Ryzen 7 5800H). Median peak
RSS was 102920 and 102688 KiB. The per-sample *.time files give wall/user/sys
seconds and peak KiB. The packet has one/four-worker shader measurements too.
The same transfer-capable chain served both subsequent request types.

The WSI recorder passed ASan with leak detection. The GPU run passed
address-only checking and sync validation. In both original and patched
GPU runs, LSan reported 11168 bytes in six allocations after frame 11.
Each allocation return address was at offset 0x9e74f1 or 0x9e77ad in
NVIDIA GLCore 615.71.09 according to same-process loader maps. Ownership of
the retained driver allocations is unresolved. TSan PIE startup hit the
denied personality call. A non-PIE serial recorder passed on retry. The
non-PIE hardware process faulted reading 0x1048 in TSan's allocator before
a confirmed frame (exit 66). Hardware TSan, source UBSan and shader
instrumentation remain open. san/ preserves the distinct outcomes.

Original producer archive SHA-256 is
c428f10f64d21b1088c1b33f22801de0658b6240064d1e07c802ae116ebefdea.
It remains at its supplied receipt. frames.bin is the new host-4 production
readback and live.gfxr is its new trace. switch.gfxr is the additional hardware
switch trace. The source, kit, checksums from the supplied manifest and
raw comparison data were read from the provided input. SHA256SUMS in this
packet is an integrity inventory. Detailed results and limitations are in
the final entries of docs/temporal-opcode-research-journal.md.
