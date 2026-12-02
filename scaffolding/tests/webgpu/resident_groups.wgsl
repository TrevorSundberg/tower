// Private resource-interface fixture for the browser provider.
requires readonly_and_readwrite_storage_textures;
@group(0) @binding(30) var<uniform> bias: vec3u;
@group(0) @binding(298) var volume: texture_3d<f32>;
@group(0) @binding(806) var nearest: sampler;
@group(1) @binding(4) var history: texture_storage_2d<rgba16float, read>;

@fragment fn main(@builtin(position) pixel: vec4f) -> @location(0) vec4f {
    let uvw = vec3f(1.0 + pixel.x / 2.0, pixel.y / 2.0, (floor(pixel.x / 2.0) + 0.5) / 2.0);
    let lut = textureSampleLevel(volume, nearest, uvw, 0.0);
    let prior = textureLoad(history, vec2i(pixel.xy) % vec2i(2));
    let red = select(0.003, 0.25, lut.r * 255.0 + f32(bias.x) > 40.0);
    return vec4f(red, prior.g, select(0.078125, 0.125, lut.g > 0.125), 1.0);
}
