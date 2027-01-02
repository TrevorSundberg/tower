# Shader entries

Entries for `library.graphics.shader`. Each compiles to both targets:

    tower sprite.tower --target vulkan1.1 --entry sprite_vertex -o sprite_vertex.spv
    tower sprite.tower --target webgpu-wgsl --entry sprite_vertex -o sprite_vertex.wgsl

`tests/spirv_entries.tower` compiles all of them in one process, in the way of
[the page about rows for graphics cards](../../../docs/shader-rows.md), and runs the SPIR-V in a small
model of a card. It also calls the same functions on the processor, through
`library.graphics.shader_host`, and both have to give the same bits. Then
`tests/platform/gpu_case_checks.tower` runs the compute entries on SwiftShader and on the computer's own
cards, with the same numbers.

| Source | Entries | Covers |
| --- | --- | --- |
| `sprite` | `sprite_vertex`, `sprite_pixel` | indices, uniform and storage fetch, smooth and flat varyings, texel load |
| `field` | `field` | six buffers, sub-word fields, nested loops, early returns, signed division |
| `filter` | `screen_vertex`, `filter_pixel`, `hole_pixel`, `shrink` | sampling, uniform arrays, two targets, discard, storage image |
| `samples` | `tile_vertex`, `tile_pixel`, `formats` | integer varyings, nearest and repeat samplers, automatic level, texture size, three image formats |
| `edges` | `edges`, `gather` | division by zero, wide shifts, saturation, clamped indices, workgroup memory |
| `math` | `math` | `f32` functions |
| `names` | `names` | the other names of these functions, as C has them |
| `alias` | `alias` | a literal that reads the record it replaces, which behaves as on the CPU, and resources in group 1 |
| `library_modules` | `library_numbers`, `library_scene` | the functions that [the library](../../../docs/library-modules.md) promises for shaders |
| `barriers` | `together`, `apart` | barriers that a whole workgroup reaches together, although conditions around and before them differ |
| `refusals` | all | each entry must fail with its own message. From rows, `infinite` has none |

The CPU traps where the results of `edges` are defined, and it has no barriers. So `spirv_entries.tower` has
the expected numbers of `edges`, `gather`, `together` and `apart` itself.

`library_results.tower` has the functions behind `library_modules`. The module shaders use them too, and
`tests/platform/gpu_draw_checks.tower` compares the numbers of a graphics card with its own.

The tests also compile the entries of `sprite_shader` and `line_shader` in `library/graphics`.
