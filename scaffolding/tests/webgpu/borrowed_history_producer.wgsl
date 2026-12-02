// Private temporal control. Make a stale previous image observable in the next pixel.
@group(0) @binding(30) var<uniform> inputs: array<vec4f,8>;
@group(1) @binding(196) var previous: texture_2d<f32>;
@group(1) @binding(4) var current: texture_storage_2d<rgba16float,write>;

@compute @workgroup_size(1) fn main(@builtin(global_invocation_id) id: vec3u) {
    let point = vec2i(id.xy);
    let prior = textureLoad(previous, point, 0);
    textureStore(current, point, select(inputs[0], inputs[1], prior.r == inputs[0].r));
}
