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
