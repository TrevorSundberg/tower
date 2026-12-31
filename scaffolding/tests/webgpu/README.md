# The browser provider on a real WebGPU device

`check webgpu/` ([how the check works](../../../docs/ci/check.md)) builds these programs and runs them
in the locked browser without a window, on SwiftShader and on every graphics card that the browser can
use. `run.mjs` gives each check a fresh page, because the observers replace methods of WebGPU to
record which calls arrive. They compare mapped bytes, the order of the calls and when resources end.

| Check | Program | What it holds against a reference |
| --- | --- | --- |
| texture copy | `texture_copy.tower` | Copies between buffers and a texture with offsets and padded rows, once more without Tower. If the browser or a driver changes bytes beside the pixels, the check says so, and Tower has to get the same bytes |
| storage read | `storage_read.tower` | A storage texture that a fragment reads, edited between two draws, and the error for a view of the wrong format |
| resident groups | `resident_groups.tower` | One pipeline over four frames with two groups. Nothing ends before its own frame is complete |
| linked pair | `pair_app.tower` | Two shaders that were compiled apart and linked, with an indexed indirect draw |
| indexed draws in a recording | `caller_indexed.tower` | Draws into an encoder that belongs to the page, up to 121 MiB into the buffer of arguments |
| counted draws in a pass | `post_commands.tower` | Draws into an open pass of the page, with a count from the GPU or from a bundle |
| mixed group | `mixed_group.tower` | A uniform, a texture with three dimensions and a sampler in one group, for three formats |

The mixed group holds the first queue notification through the second submission. Between its draws it
requests a replacement with unsigned integer color output and checks which pipeline the second pass
really binds. It runs once without its sampler. A separate copy submission then shows that the draw
left the attachment untouched. The reference comes from `mixed_color_reference.tower`, which works on
the processor. Devices round the sRGB curve either way, so bytes that went through it may differ by one.

`borrowed_history.tower` needs a lookup table that is not in this repository, `first_instance.mjs` a
website and native pictures of the same scene, and `observe_srgb_attachment.mjs` two archives of one
measurement ([notes](srgb_attachment.md)). They run only by hand.

## Indexed Tower vertex and flat RGB fragment

The one-shot entries `pair.tower` and `native_pair.tower` import the typed
selectors from `pair_stages.tower` and their respective application bodies.
Make compiles each of those same selectors as a separate accessor object.
The application body consumes the two products through the ordinary Tower
byte-accessor ABI. A vertex taking a full-width `u32` index writes
clip XYZW and flat RGB. The fragment takes a pointer to a record with three
`f32` fields named `r`, `g`, and `b` and writes an `f32_4`. The fixture
uses the existing `FragmentColor` name for that vector.
Apply the same `[flat_location(n)]` to the two declarations. The linked stage package carries the checked location, stage and format into
the application’s memory shader descriptor. Independent package builds supply
the reference bytes and textual receipts for the device observer.
The browser entries are `vs` and `fs`, and both Vulkan entries are `main`.

The check compiles each shader three times: as a file with its receipt, as an object with
`--emit shader-object`, which `pair.wasm` links, and inside `caller_indexed.wasm` through the selector
that this program imports. `linked_once.tower` finds the header and the bytes of the file exactly once
in the finished program. By hand:

```sh
for stage in vertex fragment; do
  tower "scaffolding/tests/webgpu/pair_${stage}_stage.tower" --emit shader-object --webidl \
    --target wasm32-unknown-unknown --foundation scaffolding/foundation.tower \
    --providers scaffolding/library/graphics/providers/catalog.tower -o "$stage.o"
done
tower scaffolding/tests/webgpu/pair_app.tower --target wasm32-unknown-unknown \
  --foundation scaffolding/foundation.tower --link vertex.o --link fragment.o -o pair.wasm
```

After an edit of the application only the last command is needed. A differing location in one of the
two declarations rejects the pipeline. For Vulkan give the stages `--api vulkan --shader-tools SDK`
and link `native_pair_app.tower` with the loader. That program writes the fenced picture to
`device.rgba`, four times `ff 00 00 40`, and the GPU copy of the draw record to `device.args`.
`ROTATE=1` rotates the first vertex and `HIGH=1` raises its effective index to 65536, and both give
four times `00 ff 00 40`.
