var<private> global: vec4<f32>;
var<private> global_1: vec4<f32>;

fn function() {
    var phi_31_: u32;
    var phi_32_: u32;

    let _e6 = global;
    let _e8 = u32(_e6.x);
    let _e10 = u32(_e6.y);
    if (_e8 < _e10) {
        phi_32_ = 11822100u;
    } else {
        if (_e8 > _e10) {
            phi_31_ = 2643169u;
        } else {
            phi_31_ = 14745599u;
        }
        let _e14 = phi_31_;
        phi_32_ = _e14;
    }
    let _e16 = phi_32_;
    global_1 = unpack4x8unorm((4278190080u | _e16));
    return;
}

@fragment 
fn main(@builtin(position) param: vec4<f32>) -> @location(0) vec4<f32> {
    global = param;
    function();
    let _e3 = global_1;
    return _e3;
}
