var<private> global: u32;
var<private> global_1: vec4<f32>;

fn function() {
    let _e5 = global;
    global_1 = unpack4x8unorm((4278190080u | ((_e5 * 2365747u) + 5942056u)));
    return;
}

@fragment 
fn main(@location(0) @interpolate(flat) param: u32) -> @location(0) vec4<f32> {
    global = param;
    function();
    let _e3 = global_1;
    return _e3;
}
