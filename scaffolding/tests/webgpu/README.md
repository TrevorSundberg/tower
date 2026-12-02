## Resident mixed group on three attachment formats

Build from the repository root with the documented Linux x64 bootstrap,
LLVM 19, and the Playground's Node dependencies installed. Set `CHROMIUM`
to a WebGPU-capable Chromium executable on the GPU host.

```sh
out=$(mktemp -d)
tc=bootstrap/linux-x64/towerc
for pair in mixed_group:mixed mixed_color_reference:reference; do
  "$tc" "scaffolding/tests/webgpu/${pair%:*}.tower" --jobs 1 \
    --foundation scaffolding/foundation.tower --target wasm32-unknown-unknown \
    -o "$out/${pair#*:}.wasm"
done
cp playground/src/{graphics-imports,host-bytes}.mjs "$out/"
cp scaffolding/examples/shader_fragment/webgpu/shaders/triangle.wgsl "$out/"
cp scaffolding/tests/webgpu/mixed_group_fragment.wgsl "$out/"
echo '<!doctype html><meta charset="utf-8"><body></body>' > "$out/index.html"
python3 -m http.server 18791 --bind 127.0.0.1 --directory "$out" &
server=$!
trap 'kill "$server"; wait "$server"' EXIT
node scaffolding/tests/webgpu/observe_mixed_group.mjs \
  http://127.0.0.1:18791/index.html "$out/reference.wasm" "$out/results"
```

The observer opens a fresh hardware device per case. It retains a separate
copy submission for the missing-sampler control so an invalid draw cannot
invalidate the readback. The positive case holds the first queue notification
through the second submission. Between draws it requests a replacement
with unsigned integer color output and checks the pipeline actually
rebound by the second pass.

The CPU reference takes PR 23's two linear packets and applies PR 21's
transfer function. It compares all bytes of the mapped attachment and
decoded canvas screenshot. The command exits nonzero on any failed arm and
keeps the trace, PNGs, raw rows and byte offsets. On host 12, blue at (1,1)
was 160 on both sRGB targets, against 159 in the reference. Both linear
frames and all three missing-sampler controls passed.

For the matched linear comparison, copy PR 23's verified `serve/mixed.wasm`
to `$out/pr23.wasm` and its `serve/graphics-imports.mjs` to `$out/pr23.mjs`.
Append `measure` to the observer command and use a separate results directory.
Both arms draw the same two packets, attempt the same rejected replacement,
and undergo the same mapping, screenshot and ownership checks. Sample zero
warms the browser. Samples one through six alternate order on one idle GPU.

## Indexed Tower vertex and flat RGB fragment

Each application imports both typed selectors from `pair_stages.tower`.
The provider resolves their declarations in one ordinary compile request. A vertex taking a full-width `u32` index writes
clip XYZW and flat RGB. The fragment takes a pointer to a record with three
`f32` fields named `r`, `g`, and `b` and writes a nominal `FragmentColor`.
Apply the same `[flat_location(n)]` to the two declarations. The linked stage package carries the checked location, stage and format into
the application’s memory shader descriptor. Independent package builds supply
the reference bytes and textual receipts for the device observer.
The browser entries are `vs` and `fs`, and both Vulkan entries are `main`.

Run these commands from the checkout root with LLVM 19, GNU Make, SPIRV-Tools,
a Vulkan loader and the Khronos validation layer installed.

```sh
out=$(mktemp -d)
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC="$out/compiler/towerc" SDK=/usr SYSROOT=/ CC=clang-19
rules="$PWD/scaffolding/tests/webgpu/Makefile"
mkdir "$out/stock"
make -C "$out/stock" -f "$rules" pair caller.wasm
(cd "$out/stock" && ./native_pair && od -An -tx1 device.rgba)
```

The fenced image contains four copies of `ff 00 00 40`. The 20-byte
`device.args` file is the GPU copy of the indexed draw record. `ROTATE=1`
rotates the first vertex and `HIGH=1` raises its effective index to 65536.
Each produces four copies of `00 ff 00 40`. Compare `bound_vertex.spv`
and `bound_fragment.spv` with the corresponding compiled packages.

For the relocation and edit, copy the two selectors and both
`indexed_*.tower` stages to a private shader directory. Set both locations
to 3, then build with `shader_dir=/absolute/path/to/shaders`. Change
`color.b = input.b` to `color.b = input.r` in the fragment alone. The
negative-base draw then gives `ff 00 ff 40`. A differing location rejects
the pipeline. A bad field name rejects the source and preserves the previous
stage bytes, manifests and application.

In a loopback document, serve the two WGSL artifacts and `pair.wasm` under
each variant's URL. Keep the checkout-relative paths to
`check_flat_pair.mjs`, `flat_reference.wgsl`, `caller_indexed.wgsl`, and the
Playground graphics imports. Run `checkFlatPair('/stock',
'/relocated/vertex.wgsl', false)`, reverse the paths for the relocated pair,
and use `checkFlatPair('/edit', '/stock/vertex.wgsl', true)` for the edit.
The function compares all four mapped pixels and all indirect words after
completion and verifies both module inputs at pipeline creation. The separate
`checkCallerIndexed` still uses the resource-consuming fragment.
