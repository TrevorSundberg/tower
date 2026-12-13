cmake_minimum_required(VERSION 3.20)
project(IntgineNativeFixtures NONE)

get_filename_component(repo "${CMAKE_CURRENT_SOURCE_DIR}/../../.." ABSOLUTE)
get_filename_component(driver_dir "${TOWER_FIXTURE_COMPILER}" DIRECTORY)
# Intgine fixtures compare byte-for-byte reference traces. Keep those checks
# on the explicit deterministic numeric profile while ordinary release builds
# use the target's hardware floating-point instructions by default.
set(flags --target x86_64-pc-linux-gnu --cc "${TOWER_FIXTURE_CC}" --numeric-semantics deterministic)
if(TOWER_FIXTURE_SYSROOT)
  list(APPEND flags --sysroot "${TOWER_FIXTURE_SYSROOT}")
endif()

# A newly added module can shadow a path recorded by an earlier depfile.
# Contents of resolved imports and link inputs are tracked by towerc itself.
file(GLOB_RECURSE module_paths CONFIGURE_DEPENDS RELATIVE "${repo}" "${repo}/scaffolding/*.tower")
file(GLOB_RECURSE installed_paths CONFIGURE_DEPENDS RELATIVE "${driver_dir}" "${driver_dir}/share/tower/*.tower")
set(inventory "${CMAKE_CURRENT_BINARY_DIR}/module-paths")
file(GENERATE OUTPUT "${inventory}" CONTENT "${module_paths}\n${installed_paths}\n")

file(GLOB fixtures CONFIGURE_DEPENDS RELATIVE "${repo}" "${CMAKE_CURRENT_SOURCE_DIR}/crude_port/*_check.tower")
if(NOT fixtures)
  message(FATAL_ERROR "Missing native Intgine fixtures")
endif()
list(APPEND fixtures scaffolding/benchmarks/intgine/fixed_point/check_sqrt.tower
  scaffolding/benchmarks/intgine/prediction/buffer_check.tower
  scaffolding/benchmarks/intgine/prediction/stream_check.tower)
foreach(entry IN LISTS fixtures)
  get_filename_component(name "${entry}" NAME_WE)
  set(binary "${CMAKE_CURRENT_BINARY_DIR}/${name}")
  # A failed or interrupted compile must be retried even if it left a binary.
  add_custom_command(OUTPUT "${binary}" "${binary}.ready"
    COMMAND "${CMAKE_COMMAND}" -E rm -f "${binary}.ready"
    COMMAND "${TOWER_FIXTURE_COMPILER}" "${entry}" ${flags} -o "${binary}" --depfile "${binary}.d"
    COMMAND "${CMAKE_COMMAND}" -E touch "${binary}.ready"
    DEPENDS "${repo}/${entry}" "${TOWER_FIXTURE_COMPILER}" "${TOWER_FIXTURE_CC}" "${inventory}"
    DEPFILE "${binary}.d" WORKING_DIRECTORY "${repo}" VERBATIM)
  list(APPEND binaries "${binary}" "${binary}.ready")
  list(APPEND cases "${entry}" "${binary}")
endforeach()
add_custom_target(check-intgine
  COMMAND "${TOWER_FIXTURE_RUNNER}" --run-built ${cases}
  DEPENDS ${binaries} WORKING_DIRECTORY "${repo}" VERBATIM)
