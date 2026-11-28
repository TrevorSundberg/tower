var<private> global: i32;
var<private> global_1: vec4<f32> = vec4<f32>(0f, 0f, 0f, 1f);

fn function() {
    let _e12 = global;
    let _e13 = bitcast<u32>(_e12);
    global_1 = vec4<f32>(f32(extractBits(bitcast<i32>((((_e13 & 1u) * 4u) - 1u)), 0u, 16u)), f32(extractBits(bitcast<i32>((((_e13 & 2u) * 2u) - 1u)), 0u, 16u)), f32(extractBits(bitcast<i32>(0u), 0u, 16u)), f32(extractBits(bitcast<i32>(1u), 0u, 16u)));
    return;
}

@vertex 
fn main(@builtin(vertex_index) param: u32) -> @builtin(position) vec4<f32> {
    global = i32(param);
    function();
    let _e5 = global_1.y;
    global_1.y = -(_e5);
    let _e7 = global_1;
    return _e7;
}
