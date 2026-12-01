#include <metal_stdlib>
using namespace metal;

kernel void vertex_count(device uint &count [[buffer(0)]]) {
    count *= 3u;
}

struct FlatVertex {
    float4 position [[position]];
    uint word [[user(word)]];
};

struct FlatFragment {
    uint word [[user(word), flat]];
};

static float4 clip_position(uint index) {
    int x = int((index & 1u) * 2u) - 1;
    int y = int(index & 2u) - 1;
    return float4(float(x), float(-y), 0.0, 1.0);
}

vertex FlatVertex flat_vertex(uint index [[vertex_id]]) {
    return {clip_position(index), uint(int(short(index - 1u)))};
}

struct Streams {
    short2 xy [[attribute(0)]];
    uint word [[attribute(1)]];
};

vertex FlatVertex bound_vertex(Streams input [[stage_in]]) {
    return {float4(float(input.xy.x), -float(input.xy.y), 0.0, 4.0), input.word};
}

static float4 opaque_rgb(uint rgb) {
    return float4(rgb & 255u, (rgb >> 8) & 255u, (rgb >> 16) & 255u, 255u) / 255.0;
}

fragment float4 flat_fragment(FlatFragment input [[stage_in]]) {
    return opaque_rgb(input.word * 2365747u + 5942056u);
}

vertex float4 uniform_vertex(uint index [[vertex_id]]) {
    return clip_position(index);
}

fragment float4 uniform_fragment(float4 position [[position]], constant uint &rgb [[buffer(1)]]) {
    uint x = uint(position.x), y = uint(position.y);
    return opaque_rgb(x == y ? 14745599u : (x < y ? 11822100u : rgb));
}
