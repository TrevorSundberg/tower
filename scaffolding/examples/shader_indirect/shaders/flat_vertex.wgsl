struct VertexOutput {
    @builtin(position) member: vec4<f32>,
    @location(0) @interpolate(flat) member_1: u32,
}

var<private> global: i32;
var<private> global_1: vec4<f32> = vec4<f32>(0f, 0f, 0f, 1f);
var<private> global_2: u32;

fn function() {
    let _e13 = global;
    let _e14 = bitcast<u32>(_e13);
    global_1 = vec4<f32>(f32(extractBits(bitcast<i32>((((_e14 & 1u) * 2u) - 1u)), 0u, 16u)), f32(extractBits(bitcast<i32>(((_e14 & 2u) - 1u)), 0u, 16u)), f32(extractBits(bitcast<i32>(0u), 0u, 16u)), f32(extractBits(bitcast<i32>(1u), 0u, 16u)));
    global_2 = bitcast<u32>(extractBits(bitcast<i32>((_e14 - 1u)), 0u, 16u));
    return;
}

@vertex 
fn main(@builtin(vertex_index) param: u32) -> VertexOutput {
    global = i32(param);
    function();
    let _e6 = global_1.y;
    global_1.y = -(_e6);
    let _e8 = global_1;
    let _e9 = global_2;
    return VertexOutput(_e8, _e9);
}
