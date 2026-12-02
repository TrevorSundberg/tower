# Run the nine-word Tower compute project

Choose **Guarded word transform** in the Playground project selector and press
**Execute**. The stock project carries the checked WGSL in its shader package.
The Graphics panel reports **Compute submission complete** after readback.

To open the same sources from a ZIP, package them with their Tower libraries
from the repository root.

```bash
site=$PWD/scaffolding/examples/shader_compute/webgpu
bash "$site/package.sh" /tmp/compute.zip
```

Choose **Open**, select `compute.zip`, then **Execute**. Graph, Fast, Wasm and the dedicated
graphics worker can run the project. To select the dedicated worker, clear the
three program execution targets. The ZIP contains source files only.

Edit the multiplier from 17 to 19 in `transforms.tower` and execute again.
The `selected_mix` selector returns the imported `kernel.mix_word`. The GPU
compiler checks that declaration when its source changes. The CPU reference
calls the same transform. The browser queries the verified UTF-8 payload size,
copies that many bytes into guest memory, and passes the bounded span to WebGPU. The project's user
interface, compiler worker and WebIDL calls use shared Playground JavaScript.

## Packet and completion

`word_batch.tower` owns storage creation, pipeline selection, group 0 binding 0,
dispatch (9,1,1), the staging copy, the expectation and submit. The read/write
binding starts at byte 256 and covers nine little-endian u32s (36 bytes).
A one-invocation workgroup transforms each word. Both the storage allocation
and readable staging buffer are 304 bytes. The whole-buffer comparison covers
the 256 leading 0xa5 bytes and 12 trailing 0x5a bytes.

| Multiplier | All nine result words in hexadecimal |
| --- | --- |
| 17 | `00000011 00000000 000000aa 000002df 00001111 80000022 80000011 00000033 00000022` |
| 19 | `00000011 00000006 00000094 00000373 00001311 8000003c 80000011 ffffffcf 0000003c` |

The WebGPU provider uses one encoder, submits once, drains the queue, maps the
staging buffer, checks the borrowed expectation copied during recording, then
unmaps and destroys the buffer. The Vulkan provider orders shader writes before
the transfer read and transfer writes before the host read. It waits for the
submission fence and invalidates noncoherent staging memory before comparison.
Both backends can finish this command batch without acquiring a surface.

## Verify on Linux x64

Use LLVM 19 Clang, GNU ld, objcopy, make, SPIRV-Tools and a Vulkan 1.3 device
with a compute queue and the Khronos validation layer. The Makefile uses the
checked-in compiler and its adjacent runtime. Set `VULKAN_LOADER`,
`ATOMIC_LIBRARY` or `CC` for a separate host SDK. Set `VK_DRIVER_FILES` to
select an ICD. With `site` as above, run in Bash.

```bash
set -eu
out=$(mktemp -d)
cd "$out"
make -f "$site/Makefile" -j2
./cpu input > input.bin
./cpu expected > original.cpu
cmp input.bin "$site/input.bin"
cmp original.cpu "$site/expected.bin"
spirv-val --target-env vulkan1.1 mix_word.spv
./compute mix_word.spv "$(sha256sum mix_word.spv | cut -d' ' -f1)"
cmp readback.bin original.cpu
```

The CPU executable links the independent packet writer in `guarded_words.tower`
with the same exported transform. The native entry supplies its logical shader asset to the same
`run_word_batch` application as the browser entry. The owner verifies the shader
digest, selects device 0, runs synchronization validation and saves the mapped
packet to `readback.bin`. It exits nonzero on a failed check.

To qualify the edit, build the same sources with only the multiplier changed,
then restore them. Use separate output directories when switching input paths.

```bash
mkdir -p edited/{src/webgpu,build}
cp "$site/main.tower" edited/src/webgpu/
sed 's/x \* 17/x * 19/' "$site/../transforms.tower" > edited/src/transforms.tower
make -C edited/build -f "$site/Makefile" -j2 \
  guest="$out/edited/src/webgpu/main.tower" transform="$out/edited/src/transforms.tower"
(cd edited/build && ./compute mix_word.spv "$(sha256sum mix_word.spv | cut -d' ' -f1)")
edited/build/cpu expected > edited.cpu
cmp edited/build/readback.bin edited.cpu
cp "$site/../transforms.tower" edited/src/transforms.tower
make -C edited/build -f "$site/Makefile" -j2 \
  guest="$out/edited/src/webgpu/main.tower" transform="$out/edited/src/transforms.tower"
(cd edited/build && ./compute mix_word.spv "$(sha256sum mix_word.spv | cut -d' ' -f1)")
edited/build/cpu expected > restored.cpu
cmp edited/build/readback.bin restored.cpu
cmp restored.cpu original.cpu
```

Against the matching Playground served on loopback, with its Playwright
dependencies and Chromium installed, run the hardware check below. Set
`CHROMIUM` to select a particular browser executable. The check selects the
catalog project, executes, edits the Tower source in the editor, checks a located
malformed edit with zero submissions, restores and executes again. It records
the actual device, shader text, bindings, dispatch dimensions, queue drain and
mapped bytes, and compares the packets with the three native CPU files.

```bash
node "$site/../webgpu_check.mjs" http://127.0.0.1:4173/ --catalog "$out"
```

Stock Execute uses the installed module. A successful edit replaces the saved
module. Restoring the source recompiles it once, and opening the restored ZIP
reuses the installed receipt. Pass a source ZIP in place of `--catalog`
to exercise the Open path.
