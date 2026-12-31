# Shader entries

Entries for `library.graphics.shader`. Each compiles to both targets:

    tower sprite.tower --target vulkan1.1 --entry sprite_vertex -o sprite_vertex.spv
    tower sprite.tower --target webgpu-wgsl --entry sprite_vertex -o sprite_vertex.wgsl

The `_host.tower` programs run the same functions on the CPU through
`library.graphics.shader_host`. They write the inputs and expected results as raw
files, so a device runner can bind the inputs and compare its output.

| Source | Entries | Covers |
| --- | --- | --- |
| `sprite` | `sprite_vertex`, `sprite_pixel` | indices, uniform and storage fetch, smooth and flat varyings, texel load |
| `field` | `field` | six buffers, sub-word fields, nested loops, early returns, signed division |
| `filter` | `screen_vertex`, `filter_pixel`, `hole_pixel`, `shrink` | sampling, uniform arrays, two targets, discard, storage image |
| `samples` | `tile_vertex`, `tile_pixel`, `formats` | integer varyings, nearest and repeat samplers, automatic level, texture size, three image formats |
| `edges` | `edges`, `gather` | division by zero, wide shifts, saturation, clamped indices, workgroup memory |
| `math` | `math` | `f32` functions |
| `alias` | `alias` | a literal that reads the record it replaces, which behaves as on the CPU |
| `library_modules` | `library_numbers`, `library_scene` | the functions that [the library](../../../docs/library-modules.md) promises for shaders |
| `barriers` | `together` | barriers that a whole workgroup reaches together, although conditions around and before them differ |
| `refusals` | all | each entry must fail with its own message |

`edges` has no CPU program for its first entry, because the CPU traps where the
device result is defined. Expected values follow the rules in `shader_lowering`.

`library_results.tower` has the functions behind `library_modules`. The module shaders use them too, and
`tests/platform/gpu_draw_checks.tower` compares the numbers of a graphics card with its own.

The tests also compile the entries of `sprite_shader` and `line_shader` in `library/graphics`.
