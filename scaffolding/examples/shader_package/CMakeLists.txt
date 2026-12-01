cmake_minimum_required(VERSION 3.20)
project(tower_shader_package NONE)
get_filename_component(sources "${CMAKE_CURRENT_LIST_DIR}/../.." ABSOLUTE)
set(TOWERC "${sources}/../build/native/towerc" CACHE FILEPATH "Linux host Tower compiler")
set(APP_TARGET "wasm32-unknown-unknown" CACHE STRING "Application triple")
set(PROVIDER "webgpu_browser" CACHE STRING "Selected graphics provider")
set(SHADER_TOOLS "/usr" CACHE PATH "Shader SDK with bin/spirv-as and bin/spirv-val")
set(STAGE_SOURCE "${sources}/examples/shader_indirect/shaders/count.tower" CACHE FILEPATH "Tower stage source")
set(VULKAN_LOADER "-l:libvulkan.so.1" CACHE STRING "Native Vulkan loader link input")
set(APP_SYSROOT "/" CACHE PATH "Linux application link sysroot")
set(catalog "${sources}/library/graphics/providers/catalog.tower")

# The catalog in towerc checks eligibility. Distinct package directories let
# two APIs for the same application triple coexist in an install prefix.
set(package "${APP_TARGET}/${PROVIDER}")
set(dir "${CMAKE_CURRENT_BINARY_DIR}/${package}")
set(flags --jobs 1)
set(select --providers "${catalog}" --api "${PROVIDER}")
set(suffix_vulkan spv)
set(suffix_webgpu_browser wgsl)
set(suffix_d3d12 dxil)
set(suffix_metal metallib)
if(NOT DEFINED suffix_${PROVIDER})
  message(FATAL_ERROR "No package format for ${PROVIDER}")
endif()
set(asset "${dir}/count.${suffix_${PROVIDER}}")
if(PROVIDER STREQUAL "webgpu_browser")
  list(APPEND select --webidl)
else()
  list(APPEND select --shader-tools "${SHADER_TOOLS}")
endif()
add_custom_command(OUTPUT "${asset}" "${asset}.manifest"
  COMMAND "${CMAKE_COMMAND}" -E make_directory "${dir}"
  COMMAND "${TOWERC}" "${STAGE_SOURCE}" ${flags} --emit shader --target "${APP_TARGET}" ${select}
    --shader-asset count --entry vertex_count --shader-stage compute -o "${asset}" --depfile "${asset}.d"
  DEPENDS "${TOWERC}" "${STAGE_SOURCE}" "${catalog}" DEPFILE "${asset}.d" VERBATIM)
set(files "${asset}" "${asset}.manifest")

# The two runnable consumers ask for the same module, stage and device entry.
if(PROVIDER STREQUAL "webgpu_browser")
  set(entry browser.tower)
  set(app "${dir}/browser.wasm")
  install(FILES index.html DESTINATION "${package}")
elseif(APP_TARGET STREQUAL "x86_64-pc-linux-gnu" AND PROVIDER STREQUAL "vulkan")
  set(entry linux.tower)
  set(app "${dir}/load_count")
  list(APPEND flags --sysroot "${APP_SYSROOT}" --link "${VULKAN_LOADER}")
endif()
if(DEFINED app)
  set(client "${CMAKE_CURRENT_BINARY_DIR}/client.tower")
  add_custom_command(OUTPUT "${client}"
    COMMAND "${CMAKE_COMMAND}" "-Dreceipt=${asset}.manifest" "-Dentry=${CMAKE_CURRENT_LIST_DIR}/${entry}"
      "-Dclient=${client}" -P "${CMAKE_CURRENT_LIST_DIR}/pin_manifest.cmake"
    DEPENDS "${asset}.manifest" "${CMAKE_CURRENT_LIST_DIR}/${entry}" pin_manifest.cmake VERBATIM)
  add_custom_command(OUTPUT "${app}"
    COMMAND "${CMAKE_COMMAND}" -E make_directory "${dir}"
    COMMAND "${TOWERC}" "${client}" ${flags}
      --foundation "${sources}/foundation.tower" --target "${APP_TARGET}" -o "${app}" --depfile "${app}.d"
    DEPENDS "${TOWERC}" "${client}" DEPFILE "${app}.d" VERBATIM)
  install(PROGRAMS "${app}" DESTINATION "${package}")
endif()
add_custom_target(package_count ALL DEPENDS ${files} ${app})
install(FILES ${files} DESTINATION "${package}")
