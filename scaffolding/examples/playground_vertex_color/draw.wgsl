struct FlatVertex {
    @builtin(position) position: vec4<f32>,
    @location(0) @interpolate(flat) word: u32,
}

@vertex
fn bound_vertex(@location(0) xy: vec2<i32>, @location(1) color: u32) -> FlatVertex {
    return FlatVertex(vec4<f32>(f32(xy.x), -f32(xy.y), 0.0, 4.0), color);
}

@fragment
fn flat_fragment(@location(0) @interpolate(flat) word: u32) -> @location(0) vec4<f32> {
    return unpack4x8unorm(0xff000000u | (word * 2365747u + 5942056u));
}
