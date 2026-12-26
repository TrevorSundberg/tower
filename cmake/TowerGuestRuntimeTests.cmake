# Optional portable frontend for selecting W32 test declarations.
set(TOWER_ALLOCATOR_TEST_REACTOR "$ENV{TOWER_TEST_WASM}" CACHE FILEPATH "Portable Tower compiler with test selection")

function(tower_guest_wasm_selections unit provider)
  if(NOT TOWER_ALLOCATOR_TEST_REACTOR)
    return()
  endif()
  foreach(entry IN ITEMS "${unit}" "${unit}_test")
    set(work "${CMAKE_CURRENT_BINARY_DIR}/Testing/guest/${entry}")
    file(MAKE_DIRECTORY "${work}")
    add_test(NAME tower-guest-declarations-${entry} COMMAND "${guest_driver}" select "${entry}"
      "${TOWER_ALLOCATOR_NODE}" "${guest_tests}/run-guest-declarations.mjs" "${TOWER_ALLOCATOR_TEST_REACTOR}"
      "${TOWER_BOOTSTRAP_COMPILER}" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower" "${linker}" "${provider}")
    set_tests_properties(tower-guest-declarations-${entry} PROPERTIES WORKING_DIRECTORY "${work}")
  endforeach()
endfunction()

function(tower_guest_wasm_suite unit provider target test target_name)
  set(base "${CMAKE_CURRENT_BINARY_DIR}/${target}")
  tower_runtime_object(${target} "${guest_tests}/${unit}.tower" wasm32-unknown-unknown)
  add_custom_command(OUTPUT "${base}.wasm"
    COMMAND "${guest_driver}" link "${unit}" "${linker}" "${base}.o" "${provider}" "${base}.wasm"
    DEPENDS "${base}.o" "${provider}" "${linker}" "${guest_driver}" VERBATIM)
  add_custom_target(${target_name} ${ARGN} DEPENDS "${base}.wasm")
  tower_guest_wasm_selections("${unit}" "${provider}")
  add_test(NAME ${test} COMMAND "${guest_driver}" run "${unit}" "${TOWER_ALLOCATOR_NODE}"
    "${guest_tests}/run-allocator-wasm.mjs" "${base}.wasm")
endfunction()

function(tower_guest_runtime_tests)
  if(NOT TOWER_ALLOCATOR_TESTS OR NOT TOWER_ALLOCATOR_WASI_SDK)
    return()
  endif()
  find_program(TOWER_ALLOCATOR_NODE NAMES node REQUIRED)
  execute_process(COMMAND "${TOWER_ALLOCATOR_WASI_SDK}/bin/clang" --print-file-name=libc.a
    OUTPUT_VARIABLE wasi_libc OUTPUT_STRIP_TRAILING_WHITESPACE COMMAND_ERROR_IS_FATAL ANY)
  tower_guest_runtime(wasm32 wasm32-unknown-unknown wasm OFF)
  get_property(runtime GLOBAL PROPERTY TOWER_GUEST_wasm32_OBJECT)
  tower_wasi_link_tool()
  get_property(linker GLOBAL PROPERTY TOWER_WASI_LINK_TOOL)
  get_property(host GLOBAL PROPERTY TOWER_GUEST_host-library_OBJECT)
  set(guest_tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests")
  set(guest_driver "${CMAKE_CURRENT_BINARY_DIR}/guest-wasm-project")
  add_custom_command(OUTPUT "${guest_driver}.o" "${guest_driver}"
    COMMAND "${TOWER_BOOTSTRAP_COMPILER}" "${guest_tests}/guest_wasm/project.tower" --library
      --jobs "${TOWER_COMPILER_JOBS}" -o "${guest_driver}.o" --depfile "${guest_driver}.d"
    COMMAND "${TOWER_BOOTSTRAP_COMPILER}" --link-executable "${guest_driver}.o" "${host}" -ldl -o "${guest_driver}"
    DEPFILE "${guest_driver}.d"
    DEPENDS "${guest_tests}/guest_wasm/project.tower" "${host}" "${TOWER_BOOTSTRAP_COMPILER}" VERBATIM)

  tower_guest_wasm_suite(allocator_wasm "${wasi_libc}" tower-allocator-wasm tower-allocator-wasm tower-allocator-wasm)
  tower_guest_wasm_selections(guest_runtime_main "${runtime}")
  tower_guest_wasm_suite(guest_runtime_abi "${runtime}" guest-runtime-fixed-tests tower-guest-runtime-fixed tower-guest-runtime-fixed-tests ALL)
  tower_guest_wasm_suite(guest_runtime_growth "${runtime}" guest-runtime-growth-tests tower-guest-runtime-growth tower-guest-runtime-growth-tests ALL)
endfunction()
cmake_language(DEFER CALL tower_guest_runtime_tests)
