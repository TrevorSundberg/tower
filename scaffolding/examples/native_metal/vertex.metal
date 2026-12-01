#include <metal_stdlib>
using namespace metal;

struct Streams {
    short2 wy [[attribute(0)]];
    float red [[attribute(1)]];
};
struct Vertex {
    float4 position [[position]];
    float red [[user(red)]];
};

[[host_name("main")]]
vertex Vertex perspective(Streams input [[stage_in]]) {
    return {float4(-3.0, -float(input.wy.y), 0.0, float(input.wy.x)), input.red};
}
