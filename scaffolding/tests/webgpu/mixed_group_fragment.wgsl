// WebIDL input for the provider regression. Sample both z slices and repeat U.
@group(0) @binding(30) var<uniform> bias: vec3u;
@group(0) @binding(298) var volume: texture_3d<f32>;
@group(0) @binding(806) var nearest: sampler;

@fragment fn main(@builtin(position) pixel: vec4f) -> @location(0) vec4f {
    let uvw = vec3f(1.0 + pixel.x / 2.0, pixel.y / 2.0, (floor(pixel.x / 2.0) + 0.5) / 2.0);
    let sample = textureSampleLevel(volume, nearest, uvw, 0.0);
    return vec4f(sample.rgb + vec3f(bias) / 255.0, 1.0);
}
