struct type_4 {
    member: u32,
}

var<private> global: vec4<f32>;
var<private> global_1: vec4<f32>;
@group(0) @binding(0) 
var<uniform> global_2: type_4;

fn function() {
    var phi_37_: u32;
    var phi_38_: u32;

    let _e7 = global;
    let _e9 = u32(_e7.x);
    let _e11 = u32(_e7.y);
    let _e13 = global_2.member;
    if (_e9 < _e11) {
        phi_38_ = 11822100u;
    } else {
        if (_e9 > _e11) {
            phi_37_ = _e13;
        } else {
            phi_37_ = 14745599u;
        }
        let _e17 = phi_37_;
        phi_38_ = _e17;
    }
    let _e19 = phi_38_;
    global_1 = unpack4x8unorm((4278190080u | _e19));
    return;
}

@fragment 
fn main(@builtin(position) param: vec4<f32>) -> @location(0) vec4<f32> {
    global = param;
    function();
    let _e3 = global_1;
    return _e3;
}
