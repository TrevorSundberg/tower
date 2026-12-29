# Direct shader declarations

The bound-color application imports an ordinary Tower function once. Its CPU call returns a color and writes the caller's nominal clip-position struct. Passing the same declaration to `gpu_shader` selects its checked stage for the frame.

```tower
import tower;
import {vs} from my_vertex_shader;
import {ClipPosition} from my_vertex_shader;
import {gpu_shader} from library.graphics.direct_shader;

// Inside a function with a live frame
var position: ClipPosition;
var color = vs(-3, 2, 73, &position);
var vertex = gpu_shader(frame, vs);
```

The CPU result for these inputs is 73 and the four fields are `(-3, 2, 0, 4)`. The supplier owns the stage annotation and signature. For example, the vertex function carries `[gpu_vertex(vs)]`. The stage argument can also be a module-qualified function or an immutable binding to the same declaration. Passing a function parameter whose value is selected at runtime produces a diagnostic. The same imported `gpu_shader` accepts an asset string and forwards it to the existing asset consumer. Applications can continue to use the typed artifact and memory-source APIs.

The compiler embeds the selected provider's shader bytes and eight-byte header in the target image. The target frame creates its device modules when the application builds the pipeline. Two streams supply signed 16-bit XY and unsigned 32-bit color, each with a four-byte stride. The vertex and fragment exchange a flat unsigned 32-bit value at location zero. Each frame draws six vertices into an RGBA8 target.

## Run the application

The [Linux x64 development compiler](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-direct-shader-65a173e2-linux-x64.tar.gz) was built from `65a173e21e7d28a8bb30e142db1193f3a84c015c` with Debian LLVM 19.1.7 and the checked-in bootstrap. Its archive SHA-256 is `6511638f68e696579a3d1f0fcd3f0b4353b58574de43e18e1baf80242401162f`. Install the external LLVM 19 shared library on the host. Vulkan execution also needs a Vulkan device, loader, Khronos validation layer and SPIR-V tools. Run the following in Bash from the repository root using a fresh output directory.

```bash
set -eu
out=$(mktemp -d)
mkdir "$out/pin"
tar -xzf distributions/tower-direct-shader-65a173e2-linux-x64.tar.gz -C "$out/pin"
(cd "$out/pin" && sha256sum -c SHA256SUMS)
tc="$out/pin/towerc"
s="$PWD/scaffolding"
app="$s/examples/playground_vertex_color"
common=(--foundation "$s/foundation.tower" --providers "$s/library/graphics/providers/catalog.tower" --jobs 4)
"$tc" "$app/linked.tower" "${common[@]}" --target wasm32-unknown-unknown --webidl -o "$out/bound.wasm"
"$tc" "$app/offscreen.tower" "${common[@]}" --target x86_64-pc-linux-gnu --api vulkan \
  --shader-tools "${VULKAN_SDK:-/usr}" --link /usr/lib/x86_64-linux-gnu/libvulkan.so.1 \
  --link /usr/lib/x86_64-linux-gnu/libatomic.so.1 -o "$out/bound"
(cd "$out" && ./bound && sha256sum bound.rgba)
```

The expected SHA-256 of all 8,192 bytes is `dbd33a51a2f6a24bea0dbbf5c6c1192dd4cb03f94a1a751d38bb8b8aa359272c`. Changing `position.x = x;` to `position.x = 0;` in the imported vertex collapses both triangles and yields `ac79b5393b5ef7a9ba5f84a08e7c63e0faf228bfcc092f6d927fcf4fe50ae1d4`. Both values come from the [CPU fixture](../shader_vertex_color/webgpu/fixture.tower). The real application checks a CPU input with zero X so the same CPU assertion holds for both renderings.

The editor regression uses the built Playground and an available WebGPU adapter. It checks full readbacks, edits, stage mismatch, retained pixels and ZIP reopening.

```bash
(cd playground && npx playwright test --project desktop --workers 1 graphics-projects.spec.mjs \
  --grep 'bound vertex colors executes imported stages')
```
