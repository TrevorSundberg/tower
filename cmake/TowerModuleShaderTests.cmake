# Module shaders (library.graphics.shader_modules, tower --emit wgsl-module|glsl-module): every
# output form of the fixtures, the tables of --one-module, the CPU bodies of the intrinsics, and each
# refusal with its message.
# Check the exit status and saved output as well as the diagnostic.
if(CMAKE_SCRIPT_MODE_FILE AND DEFINED shader_rejection)
  file(WRITE "${shader_rejection}" "existing shader output\n")
  file(SHA256 "${shader_rejection}" before)
  file(WRITE "${shader_rejection}.d" "existing dependencies\n")
  file(SHA256 "${shader_rejection}.d" dep_before)
  execute_process(COMMAND "${compiler}" "${input}" -o "${shader_rejection}" --depfile "${shader_rejection}.d"
    --bedrock "${resources}/bedrock.tower" --foundation "${resources}/foundation.tower" ${flags}
    RESULT_VARIABLE status OUTPUT_VARIABLE report ERROR_VARIABLE report)
  file(SHA256 "${shader_rejection}" after)
  file(SHA256 "${shader_rejection}.d" dep_after)
  string(FIND "${report}" "${expected}" diagnostic)
  if(NOT status STREQUAL "1" OR diagnostic EQUAL -1 OR NOT before STREQUAL after OR NOT dep_before STREQUAL dep_after)
    message(FATAL_ERROR "Expected rejection with '${expected}' and unchanged files. Exit ${status}, output ${before} -> ${after}, depfile ${dep_before} -> ${dep_after}\n${report}")
  endif()
  return()
endif()
if(NOT TARGET tower)
  return()
endif()
set(module_shader_cases "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/module_shaders")
set(module_shader_output "${CMAKE_CURRENT_BINARY_DIR}/Testing/Temporary/module-shaders")
file(MAKE_DIRECTORY "${module_shader_output}")
function(tower_module_shader_test name source output)
  add_test(NAME "${name}" COMMAND $<TARGET_FILE:tower> "${module_shader_cases}/${source}.tower" ${ARGN}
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
add_test(NAME tower-module-shader-compute-one-tables COMMAND $<TARGET_FILE:tower> --test "${module_shader_output}/compute_one_test.tower"
  --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
  --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
set_tests_properties(tower-module-shader-compute-one-tables PROPERTIES FIXTURES_REQUIRED module_shader_one TIMEOUT 120
  LABELS "native;focused")
# Programs compile generated modules as libraries, whose module variables need compile-time initializers.
add_test(NAME tower-module-shader-compute-one-library COMMAND $<TARGET_FILE:tower> "${module_shader_output}/compute_one.tower" --library
  -o "${module_shader_output}/compute_one.o"
  --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
  --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
set_tests_properties(tower-module-shader-compute-one-library PROPERTIES FIXTURES_REQUIRED module_shader_one TIMEOUT 120
  LABELS "native;focused")
# Compare per-entry WGSL and bounded groups against the original shared module.
foreach(count IN ITEMS 1 2)
  tower_module_shader_test(tower-module-shader-group-${count} compute compute_group_${count}.tower
    --emit wgsl-module --entries-per-module ${count})
  set_tests_properties(tower-module-shader-group-${count} PROPERTIES FIXTURES_SETUP module_shader_groups)
endforeach()
# Tower resolves the owner module by removing the _test suffix.
configure_file("${module_shader_cases}/compute_groups_test.tower" "${module_shader_output}/compute_group_2_test.tower" COPYONLY)
add_test(NAME tower-module-shader-group-tables COMMAND $<TARGET_FILE:tower> --test "${module_shader_output}/compute_group_2_test.tower"
  --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
  --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
set_tests_properties(tower-module-shader-group-tables PROPERTIES FIXTURES_REQUIRED "module_shader_one;module_shader_groups"
  TIMEOUT 120 LABELS "native;focused")
add_test(NAME tower-module-shader-group-library COMMAND $<TARGET_FILE:tower> "${module_shader_output}/compute_group_2.tower" --library
  -o "${module_shader_output}/compute_group_2.o"
  --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
  --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
set_tests_properties(tower-module-shader-group-library PROPERTIES FIXTURES_REQUIRED module_shader_groups TIMEOUT 120
  LABELS "native;focused")
function(tower_group_rejection name suffix expected)
  add_test(NAME tower-module-shader-${name} COMMAND "${CMAKE_COMMAND}"
    "-Dcompiler=$<TARGET_FILE:tower>" "-Dinput=${module_shader_cases}/compute.tower"
    "-Dresources=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" "-Dflags=${ARGN}"
    "-Dshader_rejection=${module_shader_output}/${name}.${suffix}" "-Dexpected=${expected}" -P "${CMAKE_CURRENT_LIST_FILE}")
  set_tests_properties(tower-module-shader-${name} PROPERTIES TIMEOUT 120 LABELS "native;focused")
endfunction()
set(invalid_count "Use --entries-per-module once")
foreach(count IN ITEMS 0 -1 4294967296 1x)
  tower_group_rejection(invalid-group-${count} tower "${invalid_count}" --emit wgsl-module --entries-per-module ${count})
endforeach()
tower_group_rejection(repeat-group tower "${invalid_count}" --emit wgsl-module --entries-per-module 1 --entries-per-module 2)
set(invalid_group "--entries-per-module requires --emit wgsl-module")
tower_group_rejection(group-one tower "${invalid_group}" --emit wgsl-module --entries-per-module 1 --one-module)
tower_group_rejection(group-entry tower "${invalid_group}" --emit wgsl-module --entry blocks --entries-per-module 2)
tower_group_rejection(group-glsl tower "${invalid_group}" --emit glsl-module --entries-per-module 2)
tower_group_rejection(group-json json "${invalid_group}" --emit wgsl-module --entries-per-module 2)
tower_group_rejection(group-case ToWeR "${invalid_group}" --emit wgsl-module --entries-per-module 2)
tower_group_rejection(group-missing tower "Missing argument for" --emit wgsl-module --entries-per-module)
tower_group_rejection(group-object o "${invalid_group}" --emit object --entries-per-module 2)
tower_module_shader_test(tower-module-shader-graphics-wgsl graphics graphics.json --emit wgsl-module)
tower_module_shader_test(tower-module-shader-graphics-glsl graphics graphics_glsl.json --emit glsl-module)
tower_module_shader_test(tower-module-shader-graphics-entry graphics scene.glsl --emit glsl-module --entry scene)
# Share the vertex input and transform feedback case with the portable compiler.
tower_module_shader_test(tower-module-shader-feedback ../../../distribution/checks/feedback feedback_generated.tower --emit glsl-module)
set_tests_properties(tower-module-shader-feedback PROPERTIES FIXTURES_SETUP module_shader_feedback)
configure_file("${module_shader_cases}/feedback_generated_test.tower" "${module_shader_output}/feedback_generated_test.tower" COPYONLY)
add_test(NAME tower-module-shader-feedback-bindings COMMAND $<TARGET_FILE:tower> --test "${module_shader_output}/feedback_generated_test.tower"
  --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
  --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
set_tests_properties(tower-module-shader-feedback-bindings PROPERTIES FIXTURES_REQUIRED module_shader_feedback TIMEOUT 120 LABELS "native;focused")
add_test(NAME tower-module-shader-cpu COMMAND $<TARGET_FILE:tower> --test "${module_shader_cases}/cpu.tower"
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
  "bad_input|A fragment entry takes nothing or one FragmentInput"
  "fragment_port|require a GLSL vertex entry|glsl"
  "writes_attribute|cannot write a uniform, constant, override or input|glsl"
  "bad_port|A vertex attribute or output needs a scalar or vector|glsl"
  "bad_size|Point size needs an f32|glsl"
  "two_sizes|A vertex entry has only one point size|glsl")
foreach(case IN LISTS module_shader_refusals)
  string(REPLACE "|" ";" parts "${case}")
  list(GET parts 0 entry)
  list(GET parts 1 message)
  list(APPEND parts wgsl)
  list(GET parts 2 dialect)
  tower_module_shader_test("tower-module-shader-refuses-${entry}" refusals "refused-${entry}.${dialect}" --emit "${dialect}-module" --entry "${entry}")
  set_tests_properties("tower-module-shader-refuses-${entry}" PROPERTIES PASS_REGULAR_EXPRESSION "${message}")
endforeach()
tower_module_shader_test(tower-module-shader-refuses-one-entry compute refused-one.json --emit wgsl-module --one-module --entry blocks)
set_tests_properties(tower-module-shader-refuses-one-entry PROPERTIES PASS_REGULAR_EXPRESSION "--one-module requires wgsl-module without --entry")
