# Module shaders (library.graphics.shader_modules, towerc --emit wgsl-module|glsl-module): every
# output form of the fixtures, the tables of --one-module, the CPU bodies of the intrinsics, and each
# refusal with its message.
if(NOT TARGET towerc)
  return()
endif()
set(module_shader_cases "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/module_shaders")
set(module_shader_output "${CMAKE_CURRENT_BINARY_DIR}/Testing/Temporary/module-shaders")
file(MAKE_DIRECTORY "${module_shader_output}")
function(tower_module_shader_test name source output)
  add_test(NAME "${name}" COMMAND $<TARGET_FILE:towerc> "${module_shader_cases}/${source}.tower" ${ARGN}
    -o "${module_shader_output}/${output}"
    --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
    --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
  set_tests_properties("${name}" PROPERTIES TIMEOUT 120 LABELS "native;focused")
endfunction()
tower_module_shader_test(tower-module-shader-compute-json compute compute.json --emit wgsl-module)
tower_module_shader_test(tower-module-shader-compute-tower compute compute_module.tower --emit wgsl-module)
tower_module_shader_test(tower-module-shader-compute-one compute compute_one.json --emit wgsl-module --one-module)
tower_module_shader_test(tower-module-shader-compute-entry compute blocks.wgsl --emit wgsl-module --entry blocks)
# The tables of --one-module as a Tower module, read by compute_one_test.tower beside it.
tower_module_shader_test(tower-module-shader-compute-one-tower compute compute_one.tower --emit wgsl-module --one-module)
set_tests_properties(tower-module-shader-compute-one-tower PROPERTIES FIXTURES_SETUP module_shader_one)
configure_file("${module_shader_cases}/compute_one_test.tower" "${module_shader_output}/compute_one_test.tower" COPYONLY)
add_test(NAME tower-module-shader-compute-one-tables COMMAND $<TARGET_FILE:towerc> --test "${module_shader_output}/compute_one_test.tower"
  --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
  --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
set_tests_properties(tower-module-shader-compute-one-tables PROPERTIES FIXTURES_REQUIRED module_shader_one TIMEOUT 120
  LABELS "native;focused")
# Programs compile generated modules as libraries, whose module variables need compile-time initializers.
add_test(NAME tower-module-shader-compute-one-library COMMAND $<TARGET_FILE:towerc> "${module_shader_output}/compute_one.tower" --library
  -o "${module_shader_output}/compute_one.o"
  --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
  --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
set_tests_properties(tower-module-shader-compute-one-library PROPERTIES FIXTURES_REQUIRED module_shader_one TIMEOUT 120
  LABELS "native;focused")
tower_module_shader_test(tower-module-shader-graphics-wgsl graphics graphics.json --emit wgsl-module)
tower_module_shader_test(tower-module-shader-graphics-glsl graphics graphics_glsl.json --emit glsl-module)
tower_module_shader_test(tower-module-shader-graphics-entry graphics scene.glsl --emit glsl-module --entry scene)
add_test(NAME tower-module-shader-cpu COMMAND $<TARGET_FILE:towerc> --test "${module_shader_cases}/cpu.tower"
  --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
  --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
set_tests_properties(tower-module-shader-cpu PROPERTIES TIMEOUT 120 LABELS "native;focused")
set(module_shader_refusals
  "wide_group|A compute workgroup has 1 to 1024 invocations"
  "returns_value|A compute entry returns void"
  "doubles|Shaders support only i32, u32, f32, bool, usize as u32"
  "traps|Shader code cannot trap"
  "recursive|Shader functions cannot be recursive"
  "writes_uniform|Shader code cannot write a uniform, constant, override or input"
  "bad_input|A fragment entry takes nothing or one FragmentInput")
foreach(case IN LISTS module_shader_refusals)
  string(REPLACE "|" ";" parts "${case}")
  list(GET parts 0 entry)
  list(GET parts 1 message)
  tower_module_shader_test("tower-module-shader-refuses-${entry}" refusals "refused-${entry}.wgsl" --emit wgsl-module --entry "${entry}")
  set_tests_properties("tower-module-shader-refuses-${entry}" PROPERTIES PASS_REGULAR_EXPRESSION "${message}")
endforeach()
tower_module_shader_test(tower-module-shader-refuses-one-entry compute refused-one.json --emit wgsl-module --one-module --entry blocks)
set_tests_properties(tower-module-shader-refuses-one-entry PROPERTIES PASS_REGULAR_EXPRESSION "or --one-module with wgsl-module")
