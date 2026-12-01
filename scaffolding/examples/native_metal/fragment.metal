#include <metal_stdlib>
using namespace metal;

struct Vertex {
    float red [[user(red)]];
};

[[host_name("main")]]
fragment float4 pixel(Vertex input [[stage_in]]) {
    return float4(input.red, 0.0, 0.0, 1.0);
}
