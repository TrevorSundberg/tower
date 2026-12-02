// The binding starts at an aligned arena offset. x addresses the six words
// within that binding, y controls indexCount and z controls drawCount.
@group(0) @binding(0) var<storage, read_write> arena: array<u32>;
@group(0) @binding(1) var<uniform> input: vec4u;

@compute @workgroup_size(1) fn produce() {
    let i = input.x;
    arena[i] = input.y;
    arena[i + 1] = 1;
    arena[i + 2] = 0;
    arena[i + 3] = bitcast<u32>(0i);
    arena[i + 4] = 0;
    arena[i + 5] = input.z;
}
