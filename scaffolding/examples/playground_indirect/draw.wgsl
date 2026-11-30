// Only the vertexCount word of the indirect command is bound as storage.
@group(0) @binding(0) var<storage, read_write> count: u32;

@compute @workgroup_size(1)
fn vertex_count() {
    count = count * 3u;
}

struct FlatVertex {
    @builtin(position) position: vec4<f32>,
    @location(0) @interpolate(flat) word: u32,
}

fn clip(index: u32) -> vec4<f32> {
    let x = i32((index & 1u) * 2u) - 1;
    let y = i32(index & 2u) - 1;
    return vec4<f32>(f32(x), -f32(y), 0.0, 1.0);
}

@vertex
fn flat_vertex(@builtin(vertex_index) index: u32) -> FlatVertex {
    // Wrap to signed i16, then widen to u32 as in the Tower vertex shader.
    let word = u32(extractBits(i32(index - 1u), 0u, 16u));
    return FlatVertex(clip(index), word);
}

@fragment
fn flat_fragment(@location(0) @interpolate(flat) word: u32) -> @location(0) vec4<f32> {
    return unpack4x8unorm(0xff000000u | (word * 2365747u + 5942056u));
}

@group(0) @binding(1) var<uniform> uniform_rgb: u32;

@vertex
fn uniform_vertex(@builtin(vertex_index) index: u32) -> @builtin(position) vec4<f32> {
    return clip(index);
}

@fragment
fn uniform_fragment(@builtin(position) point: vec4<f32>) -> @location(0) vec4<f32> {
    let x = u32(point.x);
    let y = u32(point.y);
    var rgb = uniform_rgb;
    if x < y { rgb = 11822100u; }
    if x == y { rgb = 14745599u; }
    return unpack4x8unorm(0xff000000u | rgb);
}
