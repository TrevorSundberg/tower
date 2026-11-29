struct VertexOutput {
    @builtin(position) member: vec4<f32>,
    @location(0) @interpolate(flat) member_1: u32,
}

var<private> global: vec2<i32>;
var<private> global_1: u32;
var<private> global_2: vec4<f32> = vec4<f32>(0f, 0f, 0f, 1f);
var<private> global_3: u32;

fn function() {
    let _e8 = global;
    let _e13 = global_1;
    global_2 = vec4<f32>(f32(extractBits(bitcast<i32>(bitcast<u32>(_e8.x)), 0u, 16u)), f32(extractBits(bitcast<i32>(bitcast<u32>(_e8.y)), 0u, 16u)), f32(extractBits(bitcast<i32>(0u), 0u, 16u)), f32(extractBits(bitcast<i32>(4u), 0u, 16u)));
    global_3 = _e13;
    return;
}

@vertex 
fn main(@location(0) param: vec2<i32>, @location(1) param_1: u32) -> VertexOutput {
    global = param;
    global_1 = param_1;
    function();
    let _e7 = global_2.y;
    global_2.y = -(_e7);
    let _e9 = global_2;
    let _e10 = global_3;
    return VertexOutput(_e9, _e10);
}
