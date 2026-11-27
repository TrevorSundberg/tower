# Tower-only execution contracts against production compiler/interpreter objects.
option(TOWER_EXECUTION_TESTS "Build Tower execution and package tests" OFF)
function(tower_execution_tests)
  if(NOT TOWER_EXECUTION_TESTS OR NOT TARGET towerc)
    return()
  endif()
  get_property(triple GLOBAL PROPERTY TOWER_COMPILER_TRIPLE)
  get_property(source GLOBAL PROPERTY TOWER_DRIVER_PRODUCTION_SOURCE)
  set(input "${CMAKE_CURRENT_BINARY_DIR}/tower_execution_tests.tower")
  file(GENERATE OUTPUT "${input}" CONTENT "${source}import tests.execution_main;\n")
  tower_runtime_object(tower-execution-tests "${input}" "${triple}")
  get_target_property(sources towerc SOURCES)
  list(REMOVE_ITEM sources "${CMAKE_CURRENT_BINARY_DIR}/tower-driver.o")
  get_target_property(libraries towerc LINK_LIBRARIES)
  add_executable(tower-execution-tests ${sources} "${tower-execution-tests_OBJECT}")
  set_target_properties(tower-execution-tests PROPERTIES LINKER_LANGUAGE CXX)
  target_compile_options(tower-execution-tests PRIVATE -fno-exceptions)
  target_link_libraries(tower-execution-tests PRIVATE ${libraries})
  enable_testing()
  if(NOT CMAKE_CROSSCOMPILING AND NOT TOWER_SANITIZER AND triple MATCHES "^x86_64-.*linux.*gnu")
    # Use the ordinary execution driver platform, full interpreter and native workers.
    set(platform "${CMAKE_CURRENT_BINARY_DIR}/tower_execution_platform.tower")
    file(GENERATE OUTPUT "${platform}" CONTENT "${source}import tests.execution_fixture_input;\n")
    tower_runtime_object(execution-platform "${platform}" "${triple}")
    add_library(tower-execution-services SHARED ${sources} "${execution-platform_OBJECT}")
    set_target_properties(tower-execution-services PROPERTIES LINKER_LANGUAGE CXX)
    target_link_libraries(tower-execution-services PRIVATE ${libraries})
    target_link_options(tower-execution-services PRIVATE "LINKER:-z,defs")
    tower_guest_runtime(native-test "${triple}" posix ON UNINSTRUMENTED)
    tower_selected_test_count("${triple}")
    get_property(execution_guest GLOBAL PROPERTY TOWER_GUEST_native-test_OBJECT)
    add_dependencies(tower-execution-tests tower-execution-services tower-guest-native-test tower-selected-test-count)
    set(execution_services --test-native-runtime "${execution_guest}" --link "$<TARGET_FILE:tower-execution-services>"
      --link "-Wl,-rpath,$<TARGET_FILE_DIR:tower-execution-services>")
    if(TOWER_IDE_TESTS)
      set(ide_dir "${CMAKE_CURRENT_BINARY_DIR}/ide-tests")
      file(MAKE_DIRECTORY "${ide_dir}")
      file(CREATE_LINK "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" "${ide_dir}/.tower" SYMBOLIC)
      tower_runtime_object(ide-native-transport "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/ide_native_transport.tower" "${triple}")
      add_custom_target(tower-ide-native-transport DEPENDS "${ide-native-transport_OBJECT}")
      add_dependencies(tower-execution-tests tower-ide-native-transport)
      set(ide_links ${execution_services} --link "${ide-native-transport_OBJECT}")
      tower_native_companion(ide "5 tests" "${ide_dir}" ${ide_links})
      tower_native_companion(ide_hover_checks "3 tests" "${ide_dir}" ${ide_links})
      foreach(unit IN ITEMS ide_completion_checks ide_candidate_checks ide_hover_generic_checks ide_hover_grammar_checks)
        tower_native_companion(${unit} "1 test" "${ide_dir}" ${ide_links})
      endforeach()
    endif()
    foreach(unit IN ITEMS backend_pointer_order_checks editor_units)
      tower_native_companion(${unit} "1 test" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" ${execution_services})
    endforeach()
    set(pointer_dir "${CMAKE_CURRENT_BINARY_DIR}/signed-pointer-selection")
    file(MAKE_DIRECTORY "${pointer_dir}")
    tower_native_companion(backend_signed_pointer_checks "1 test" "${pointer_dir}" ${execution_services})
    set_tests_properties(tower-backend_signed_pointer_checks-direct PROPERTIES
      ENVIRONMENT "TOWER_POINTER_TEST_ROOT=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
    tower_native_companion(type_reachability_fanout "1 test" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" ${execution_services})
    tower_native_companion(editor_observations "1 test" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" ${execution_services})
    foreach(unit IN ITEMS execution_core_cases execution_semantics execution_packages execution_type_construction
        execution_cases execution_semantic_cases execution_suite execution_world execution_rejection)
      set(summary "1 test")
      if(unit STREQUAL "execution_rejection")
        set(summary "4 tests")
      endif()
      tower_native_companion(${unit} "${summary}" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" ${execution_services})
    endforeach()
    tower_native_test_selections(module-body-type module_body_type_checks "7 tests" "2 tests" ${execution_services})
    tower_native_test_selections(retained-sources retained_sources "6 tests" "1 test" ${execution_services})
    tower_native_test_selections(comptime-aggregate comptime_aggregate_checks "13 tests" "7 tests" ${execution_services})
    tower_native_test_selections(declaration-attribute declaration_attribute_checks "14 tests" "8 tests" ${execution_services})
    tower_native_test_selections(semantic-lifecycle semantic_lifecycle_checks "6 tests" "1 test" ${execution_services})
    foreach(jobs IN ITEMS 1 4)
      set_tests_properties(tower-semantic-lifecycle-owner-jobs-${jobs} tower-semantic-lifecycle-direct-jobs-${jobs}
        PROPERTIES TIMEOUT 180)
      set_tests_properties(tower-semantic-lifecycle-owner-jobs-${jobs} tower-semantic-lifecycle-direct-jobs-${jobs}
        tower-module-body-type-owner-jobs-${jobs} tower-module-body-type-direct-jobs-${jobs}
        tower-comptime-aggregate-owner-jobs-${jobs} tower-comptime-aggregate-direct-jobs-${jobs}
        tower-declaration-attribute-owner-jobs-${jobs} tower-declaration-attribute-direct-jobs-${jobs}
        tower-retained-sources-owner-jobs-${jobs} tower-retained-sources-direct-jobs-${jobs}
        PROPERTIES WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
    endforeach()
  endif()
  add_test(NAME tower-execution COMMAND tower-execution-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
  add_test(NAME tower-forward-references COMMAND tower-execution-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" forward-references)
  set_tests_properties(tower-forward-references PROPERTIES TIMEOUT 60 LABELS "native;focused")
  add_test(NAME tower-execution-resource-root COMMAND tower-execution-tests
    "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" floating)
  set_tests_properties(tower-execution-resource-root PROPERTIES
    WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
  foreach(pointer_bytes IN ITEMS 4 8)
    add_test(NAME "tower-canonical-pointer-order-${pointer_bytes}" COMMAND tower-execution-tests
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" backend-pointer-execute
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/backend_pointer_order_test.tower" "${pointer_bytes}")
    set_tests_properties("tower-canonical-pointer-order-${pointer_bytes}" PROPERTIES
      TIMEOUT 180 LABELS "native;backend;focused")
    add_test(NAME "tower-signed-pointer-order-${pointer_bytes}" COMMAND tower-execution-tests
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" backend-signed-pointer
      "${CMAKE_CURRENT_BINARY_DIR}/signed_pointer_${pointer_bytes}.tower" "${pointer_bytes}")
    set_tests_properties("tower-signed-pointer-order-${pointer_bytes}" PROPERTIES
      TIMEOUT 180 LABELS "native;backend;focused")
    add_test(NAME "tower-canonical-constant-address-${pointer_bytes}" COMMAND tower-execution-tests
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" backend-pointer-execute
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/backend_constant_address_program_test.tower" "${pointer_bytes}")
    set_tests_properties("tower-canonical-constant-address-${pointer_bytes}" PROPERTIES
      TIMEOUT 90 LABELS "native;backend;focused")
    if(TARGET tower-backend-source-tests)
      foreach(workers IN ITEMS 1 4)
        set(import_test "tower-backend-constant-address-${pointer_bytes}-${workers}")
        get_test_property("${import_test}" WORKING_DIRECTORY constant_workdir)
        set(execution_test "tower-reconstructed-constant-address-${pointer_bytes}-${workers}")
        add_test(NAME "${execution_test}" COMMAND tower-execution-tests
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" backend-pointer-execute
          "${constant_workdir}/constant_address_${pointer_bytes}_${workers}.tower" "${pointer_bytes}")
        set_tests_properties("${execution_test}" PROPERTIES WORKING_DIRECTORY "${constant_workdir}"
          FIXTURES_REQUIRED "${import_test}" TIMEOUT 90 LABELS "native;backend;focused")
      endforeach()
    endif()
  endforeach()

  if(TOWER_NATIVE AND CMAKE_SYSTEM_NAME STREQUAL "Linux" AND triple MATCHES "^x86_64-.*linux")
    add_test(NAME tower-retained-source-updates COMMAND tower-execution-tests
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" retained-sources)
    set_tests_properties(tower-retained-source-updates PROPERTIES TIMEOUT 90 LABELS "native;focused;query")
    set(capture_input "${CMAKE_CURRENT_BINARY_DIR}/tower_staged_capture_test.tower")
    file(GENERATE OUTPUT "${capture_input}" CONTENT "${source}import tests.staged_capture_publication;\n")
    tower_runtime_object(capture-host "${capture_input}" "${triple}")
    tower_runtime_object(tower-staged-capture-test
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/staged_capture_main.tower" "${triple}")
    add_executable(tower-staged-capture-test ${sources} "${tower-staged-capture-test_OBJECT}")
    set_target_properties(tower-staged-capture-test PROPERTIES LINKER_LANGUAGE CXX)
    # Keep the ordinary publication kernel and redirect its single external call in this fixture.
    tower_runtime_object(capture-interpreter "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/compiler/units/interpreter.tower"
      "${triple}" semantic_known_publish_kernel capture_publish_original)
    set(capture_objects "${capture-host_OBJECT}" "${capture-interpreter_OBJECT}")
    target_sources(tower-staged-capture-test PRIVATE ${capture_objects})
    set(capture_libraries ${libraries})
    list(REMOVE_ITEM capture_libraries tower-compiler-interpreter)
    target_link_libraries(tower-staged-capture-test PRIVATE ${capture_libraries})
    add_test(NAME tower-staged-capture-identity COMMAND tower-staged-capture-test
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
    set_tests_properties(tower-staged-capture-identity PROPERTIES TIMEOUT 90 LABELS "native;focused;query")
    if(TARGET tower-guest-native-test AND NOT TOWER_SANITIZER)
      # Give the selected guest the same host callbacks and renamed interpreter as the executable.
      add_library(tower-staged-capture-services SHARED ${sources} ${capture_objects})
      set_target_properties(tower-staged-capture-services PROPERTIES LINKER_LANGUAGE CXX)
      target_link_libraries(tower-staged-capture-services PRIVATE ${capture_libraries})
      target_link_options(tower-staged-capture-services PRIVATE "LINKER:-z,defs")
      add_dependencies(tower-staged-capture-services tower-selected-test-count tower-guest-native-test)
      get_property(capture_runtime GLOBAL PROPERTY TOWER_GUEST_native-test_OBJECT)
      foreach(entry IN ITEMS staged_capture_identity staged_capture_identity_test)
        set(path "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/${entry}.tower")
        set(summary "1 test")
        if(entry STREQUAL "staged_capture_identity")
          # The typed context reaches the budget, graph and stack companions (5 + 8 + 2).
          set(summary "16 tests")
        endif()
        foreach(jobs IN ITEMS 1 4)
          set(name "tower-selected-${entry}-jobs-${jobs}")
          add_test(NAME "${name}" COMMAND tower-selected-test-count "${summary} passed for ${path}"
            "${TOWER_BOOTSTRAP_COMPILER}" --test "${path}" --jobs "${jobs}" --test-details
            --test-native-runtime "${capture_runtime}" --link "$<TARGET_FILE:tower-staged-capture-services>"
            --link "-Wl,-rpath,$<TARGET_FILE_DIR:tower-staged-capture-services>")
          set_tests_properties("${name}" PROPERTIES WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
            LABELS "native;focused;query" TIMEOUT 90)
        endforeach()
      endforeach()
    endif()
    # The measurement owns a Linux x64 getrusage ABI. Keep it outside the
    # portable execution runner and reuse this same production link closure.
    set(profile_input "${CMAKE_CURRENT_BINARY_DIR}/tower_type_reachability_profile.tower")
    file(GENERATE OUTPUT "${profile_input}" CONTENT "${source}import tests.type_reachability_profile;\n")
    tower_runtime_object(tower-type-reachability-profile "${profile_input}" "${triple}")
    add_executable(tower-type-reachability-profile EXCLUDE_FROM_ALL
      ${sources} "${tower-type-reachability-profile_OBJECT}")
    set_target_properties(tower-type-reachability-profile PROPERTIES LINKER_LANGUAGE CXX)
    target_link_libraries(tower-type-reachability-profile PRIVATE ${libraries})
    add_custom_target(tower-measure-type-reachability
      COMMAND "$<TARGET_FILE:tower-type-reachability-profile>" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding"
      DEPENDS tower-type-reachability-profile USES_TERMINAL VERBATIM)
  endif()
endfunction()
