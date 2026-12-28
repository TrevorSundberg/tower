# Compiles every entry of the shader fixtures for both portable targets. Each entry
# of refusals.tower must stop with its own message. spirv-val also reads the
# modules where it is installed.
if(NOT TARGET towerc)
  return()
endif()
set(shader_cases "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/shader_entries")
set(shader_output "${CMAKE_CURRENT_BINARY_DIR}/Testing/Temporary/shader-entries")
file(MAKE_DIRECTORY "${shader_output}")
find_program(TOWER_SPIRV_VAL NAMES spirv-val)
function(tower_shader_entry_test name source entry target output)
  get_filename_component(path "${source}.tower" ABSOLUTE BASE_DIR "${shader_cases}")
  add_test(NAME "${name}" COMMAND $<TARGET_FILE:towerc> "${path}"
    --target "${target}" --entry "${entry}" -o "${shader_output}/${output}"
    --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
    --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
  set_tests_properties("${name}" PROPERTIES TIMEOUT 60 LABELS "native;focused")
endfunction()
# One entry for both targets.
function(tower_shader_entry_tests source entry name)
  tower_shader_entry_test("tower-shader-wgsl-${name}" "${source}" "${entry}" webgpu-wgsl "${name}.wgsl")
  tower_shader_entry_test("tower-shader-spirv-${name}" "${source}" "${entry}" vulkan1.1 "${name}.spv")
  if(TOWER_SPIRV_VAL)
    set_tests_properties("tower-shader-spirv-${name}" PROPERTIES FIXTURES_SETUP "shader-${name}")
    add_test(NAME "tower-shader-valid-${name}"
      COMMAND "${TOWER_SPIRV_VAL}" --target-env vulkan1.1 "${shader_output}/${name}.spv")
    set_tests_properties("tower-shader-valid-${name}" PROPERTIES
      FIXTURES_REQUIRED "shader-${name}" TIMEOUT 60 LABELS "native;focused")
  endif()
endfunction()
foreach(case IN ITEMS sprite:sprite_vertex sprite:sprite_pixel field:field
    filter:screen_vertex filter:filter_pixel filter:hole_pixel filter:shrink
    samples:tile_vertex samples:tile_pixel samples:formats edges:edges edges:gather math:math alias:alias)
  string(REPLACE ":" ";" parts "${case}")
  list(GET parts 0 source)
  list(GET parts 1 entry)
  tower_shader_entry_tests("${source}" "${entry}" "${entry}")
endforeach()
# The shaders that the library itself draws with.
foreach(case IN ITEMS sprite_shader:sprite_vertex sprite_shader:sprite_pixel line_shader:line_vertex line_shader:line_pixel)
  string(REPLACE ":" ";" parts "${case}")
  list(GET parts 0 source)
  list(GET parts 1 entry)
  tower_shader_entry_tests("../../library/graphics/${source}" "${entry}" "library-${entry}")
endforeach()
set(shader_refusals
  "recursion|A shader function cannot call itself"
  "read_only|This buffer is read-only"
  "odd_uniform|A uniform record must be a multiple of 16 bytes"
  "small_write|a shader writes only 32-bit buffer fields"
  "wide|64-bit integers are unavailable in a shader"
  "moved|A shader pointer must name one buffer or local"
  "pointer_result|A shader function cannot return a pointer"
  "outside|This constant index is outside the array"
  "global|A shader cannot read this module variable"
  "external|This external function is unavailable in a shader"
  "trapping|trap is unavailable in a shader"
  "twice|Two resources use this group and binding"
  "unbound|Each resource parameter needs one slot"
  "not_texture|A texture slot needs a Texture2D"
  "too_large|A workgroup has at most 256 invocations"
  "returns|A compute entry returns void"
  "no_position|The first varying field must be the f32_4 position"
  "no_location|flat names a location that this record does not have"
  "vertex_write|A vertex stage cannot write a buffer"
  "vertex_sample|sample needs screen derivatives"
  "fragment_barrier|workgroup_barrier needs a compute stage"
  "infinite|Infinity and NaN constants are unavailable"
  "no_color|A fragment entry takes a varying record and returns a color")
foreach(case IN LISTS shader_refusals)
  string(REPLACE "|" ";" parts "${case}")
  list(GET parts 0 entry)
  list(GET parts 1 message)
  tower_shader_entry_test("tower-shader-refuses-${entry}" refusals "${entry}" vulkan1.1 "refused-${entry}.spv")
  set_tests_properties("tower-shader-refuses-${entry}" PROPERTIES PASS_REGULAR_EXPRESSION "${message}")
endforeach()
