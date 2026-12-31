cmake_minimum_required(VERSION 3.20)
project(IntgineNativeFixtures NONE)

get_filename_component(repo "${CMAKE_CURRENT_SOURCE_DIR}/../../.." ABSOLUTE)
get_filename_component(driver_dir "${TOWER_FIXTURE_COMPILER}" DIRECTORY)

# Ask the same entry used by the standalone build on every configure,
# including reconfiguration triggered by a change in the module inventory.
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${TOWER_FIXTURE_PROJECT}")
foreach(input IN ITEMS sources flags)
  execute_process(COMMAND "${CMAKE_COMMAND}" -E env "TOWER_PROJECT_TARGET=${input}"
    "CC=${TOWER_FIXTURE_CC}" "TOWER_SYSROOT=${TOWER_FIXTURE_SYSROOT}" "${TOWER_FIXTURE_PROJECT}"
    WORKING_DIRECTORY "${repo}" OUTPUT_VARIABLE ${input} COMMAND_ERROR_IS_FATAL ANY)
endforeach()

# A newly added module can shadow a path recorded by an earlier depfile.
# Contents of resolved imports and link inputs are tracked by tower itself.
file(GLOB_RECURSE module_paths CONFIGURE_DEPENDS RELATIVE "${repo}" "${repo}/scaffolding/*.tower")
file(GLOB_RECURSE installed_paths CONFIGURE_DEPENDS RELATIVE "${driver_dir}" "${driver_dir}/share/tower/*.tower")
set(inventory "${CMAKE_CURRENT_BINARY_DIR}/module-paths")
file(GENERATE OUTPUT "${inventory}" CONTENT "${module_paths}\n${installed_paths}\n")

foreach(entry IN LISTS sources)
  get_filename_component(name "${entry}" NAME_WLE)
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
# Compile-only prefixes for the Tower runner. Each fixture has a binary and a ready file.
list(SUBLIST binaries 0 32 first_batch)
add_custom_target(intgine-first-batch DEPENDS ${first_batch})
list(SUBLIST binaries 0 96 through_48)
list(SUBLIST binaries 0 160 through_80)
list(SUBLIST binaries 0 224 through_112)
add_custom_target(intgine-through-48 DEPENDS ${through_48})
add_custom_target(intgine-through-80 DEPENDS ${through_80})
add_custom_target(intgine-through-112 DEPENDS ${through_112})
add_custom_target(check-intgine
  COMMAND "${TOWER_FIXTURE_RUNNER}" --run-built ${cases}
  DEPENDS ${binaries} WORKING_DIRECTORY "${repo}" VERBATIM)
