// Independent WebIDL reference paired with caller_indexed.wgsl's vertex_main.
@fragment fn stock(@location(0) @interpolate(flat) rgb: vec3f) -> @location(0) vec4f {
    return vec4f(rgb, 0.25);
}
@fragment fn edited(@location(0) @interpolate(flat) rgb: vec3f) -> @location(0) vec4f {
    return vec4f(rgb.r, rgb.g, rgb.r, 0.25);
}
