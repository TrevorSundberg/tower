// Private presentation probe. The LogC lookup follows Draw's compact present fragment.
requires readonly_and_readwrite_storage_textures;
@group(0) @binding(30) var<uniform> inputs: array<vec4f,8>;
@group(0) @binding(298) var volume: texture_3d<f32>;
@group(0) @binding(806) var lookup: sampler;
@group(1) @binding(4) var current: texture_storage_2d<rgba16float,read>;
struct Pixel { history: vec4f, uvw: vec4f, linear: vec4f }
@group(2) @binding(0) var<storage, read_write> probe: array<Pixel>;

@fragment fn main(@builtin(position) pixel: vec4f) -> @location(0) vec4f {
    let point = vec2u(pixel.xy);
    let h = textureLoad(current, point);
    let logc = clamp(log2(max(h.rgb + inputs[2].rgb,vec3f(0)) * 5.555556 + 0.047996)
                     * 0.244161 * 0.30103 + 0.386036, vec3f(0), vec3f(1));
    let side = vec3f(textureDimensions(volume));
    let uvw = (logc * (side - 1) + 0.5) / side;
    let color = vec4f(textureSampleLevel(volume,lookup,uvw,0).rgb, 1.0);
    probe[point.y * textureDimensions(current).x + point.x] = Pixel(h, vec4f(uvw,1), color);
    return color;
}
