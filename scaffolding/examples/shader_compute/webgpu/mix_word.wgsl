struct type_4 {
    member: array<u32>,
}

var<private> global: vec3<u32>;
@group(0) @binding(0) 
var<storage, read_write> global_1: type_4;

fn function() {
    let _e6 = global;
    let _e10 = global_1.member[_e6.x];
    global_1.member[_e6.x] = (((_e10 * 17u) + 34u) ^ 51u);
    return;
}

@compute @workgroup_size(1, 1, 1) 
fn main(@builtin(global_invocation_id) param: vec3<u32>) {
    global = param;
    function();
}
