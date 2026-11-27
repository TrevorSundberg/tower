# Opt-in native frontend checks beside the existing backend API tests.
# All test behavior is Tower; reuse the production compiler objects and the
# existing allocator's failure-injection mode without enabling sanitizers.
tower_runtime_object(tower-frontend-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/frontend_main.tower" "${triple}")
tower_runtime_object(tower-emission-oracle "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/syntax_emission_oracle.tower" "${triple}")
tower_runtime_object(tower-emission-cases "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/syntax_emission.tower" "${triple}")
get_property(runtime_instrumented GLOBAL PROPERTY TOWER_RUNTIME_INSTRUMENTED_OBJECT)
add_executable(tower-frontend-tests ${test_sources} "${tower-frontend-tests_OBJECT}" "${runtime_instrumented}")
target_sources(tower-frontend-tests PRIVATE "${tower-emission-oracle_OBJECT}" "${tower-emission-cases_OBJECT}")
set_target_properties(tower-frontend-tests PROPERTIES LINKER_LANGUAGE CXX)
target_compile_options(tower-frontend-tests PRIVATE -fno-exceptions)
target_compile_definitions(tower-frontend-tests PRIVATE TOWER_COMPILER_MEMORY_TESTS=1)
target_link_libraries(tower-frontend-tests PRIVATE ${test_libraries} tower-parser-fixtures)
enable_testing()
add_test(NAME tower-frontend COMMAND tower-frontend-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
add_test(NAME tower-frontend-structure-reuse COMMAND tower-frontend-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" structure-reuse)
add_test(NAME tower-frontend-emission COMMAND tower-frontend-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" emission)
set_tests_properties(tower-frontend-emission PROPERTIES TIMEOUT 180 LABELS "native;focused")
# Match focused producer checks; the full frontend suite keeps its own policy.
set_tests_properties(tower-frontend-structure-reuse PROPERTIES TIMEOUT 60 LABELS "native;focused")
foreach(selector IN ITEMS graph-components lr-components lr-scratch-budget compiler-buffer-owner compiler-work-owner)
  add_test(NAME tower-frontend-${selector} COMMAND tower-frontend-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" ${selector})
  set_tests_properties(tower-frontend-${selector} PROPERTIES TIMEOUT 60 LABELS "native;focused")
endforeach()

if(TARGET tower-response-services)
  # The response service already pairs the serial frontend with the fault allocator.
  get_property(index_guest GLOBAL PROPERTY TOWER_GUEST_native-test_OBJECT)
  add_dependencies(tower-frontend-tests tower-response-services tower-guest-native-test tower-selected-test-count)
  set(frontend_services --test-native-runtime "${index_guest}" --link "$<TARGET_FILE:tower-response-services>"
    --link "-Wl,-rpath,$<TARGET_FILE_DIR:tower-response-services>")
  tower_native_companion(parser_retention_observer "2 tests" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" ${frontend_services})
  tower_native_companion(parser_benchmark_pages "2 tests" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" ${frontend_services})
  foreach(unit IN ITEMS frontend_session_world frontend_replacement_owner frontend_session_scan
      frontend_session_view frontend_diagnostic_revision editor_world frontend_cache syntax_scan
      syntax_expansion_fixture frontend_units_allocation)
    tower_native_companion(${unit} "1 test" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" ${frontend_services})
  endforeach()
  tower_native_companion(frontend_iteration_profile "3 tests" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" ${frontend_services})
  foreach(unit IN ITEMS frontend_baselines frontend_session_format frontend_session_state)
    tower_native_companion(${unit} "2 tests" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" ${frontend_services})
  endforeach()
  foreach(unit IN ITEMS frontend_bedrock_cases frontend_format)
    tower_native_companion(${unit} "4 tests" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" ${frontend_services})
  endforeach()
  add_test(NAME tower-frontend-session-world-legacy COMMAND tower-frontend-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" session-world)
  set_tests_properties(tower-frontend-session-world-legacy PROPERTIES LABELS "native;focused" TIMEOUT 60)
  # Owner discovery also reaches the five work-budget declarations.
  tower_native_test_selections(execution-index backend_execution_index "6 tests" "1 test"
    --test-native-runtime "${index_guest}" --link "$<TARGET_FILE:tower-response-services>"
    --link "-Wl,-rpath,$<TARGET_FILE_DIR:tower-response-services>")
  foreach(selection IN ITEMS owner direct)
    foreach(jobs IN ITEMS 1 4)
      set_tests_properties(tower-execution-index-${selection}-jobs-${jobs} PROPERTIES
        ENVIRONMENT "TOWER_EXECUTION_INDEX_ROOT=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
    endforeach()
  endforeach()
endif()
