var<private> global: f32;
var<private> global_1: vec4<f32>;

fn function() {
    let _e4 = global;
    global_1 = vec4<f32>(_e4, 0f, 0f, 1f);
    return;
}

@fragment 
fn main(@location(0) param: f32) -> @location(0) vec4<f32> {
    global = param;
    function();
    let _e3 = global_1;
    return _e3;
}
