struct Vertex { @builtin(position) pos: vec4f, @location(0) @interpolate(flat) color: vec3f }
@vertex fn vertex_main(@builtin(vertex_index) i: u32) -> Vertex {
  let xy = array(vec2f(-1,-1),vec2f(3,-1),vec2f(-1,3));
  return Vertex(vec4f(xy[i%3],0,1), select(vec3f(1,0,0),vec3f(0,1,0),i >= 3));
}
@group(0) @binding(30) var<uniform> gain: vec4f;
@group(0) @binding(298) var lut: texture_3d<f32>;
@group(0) @binding(806) var lut_sampler: sampler;
@group(1) @binding(4) var history: texture_storage_2d<rgba16float,read>;
@fragment fn fragment_main(v: Vertex) -> @location(0) vec4f {
  let scale = gain.x * textureSampleLevel(lut,lut_sampler,vec3f(0.5),0).x + textureLoad(history,vec2i(0)).x;
  return vec4f(v.color * scale,1);
}
