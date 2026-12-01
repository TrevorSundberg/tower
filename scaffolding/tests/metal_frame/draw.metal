#include <metal_stdlib>
using namespace metal;

struct Input { float x [[attribute(0)]]; };

vertex float4 cover(Input in [[stage_in]], uint vertex_id [[vertex_id]]) {
    return float4(in.x, vertex_id == 2 ? 3.0 : -1.0, 0.0, 1.0);
}
fragment float4 color(constant uint &rgb [[buffer(1)]]) {
    return float4(rgb & 255u, (rgb >> 8) & 255u, (rgb >> 16) & 255u, 255u) / 255.0;
}
kernel void add_two(device uint *words [[buffer(0)]], uint index [[thread_position_in_grid]]) {
    words[index] += 2u;
}
