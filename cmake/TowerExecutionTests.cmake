include("${CMAKE_CURRENT_LIST_DIR}/TowerPlatformTests.cmake")

# Tower-only execution contracts against production compiler/interpreter objects.
option(TOWER_EXECUTION_TESTS "Build Tower execution and package tests" OFF)
function(tower_execution_tests)
  if(NOT TOWER_EXECUTION_TESTS OR NOT TARGET tower)
    return()
  endif()
  get_property(triple GLOBAL PROPERTY TOWER_COMPILER_TRIPLE)
  get_property(source GLOBAL PROPERTY TOWER_DRIVER_PRODUCTION_SOURCE)
  get_property(io_source GLOBAL PROPERTY TOWER_DRIVER_IO_SOURCE)
  set(input "${CMAKE_CURRENT_BINARY_DIR}/tower_execution_tests.tower")
  file(GENERATE OUTPUT "${input}" CONTENT "${io_source}import tests.execution_main;\n")
  tower_runtime_object(tower-execution-tests "${input}" "${triple}")
  # Keep the independent oracles and syntax fixtures in separate units
  # so the interpreter tests fit the bootstrap's semantic budget.
  tower_runtime_object(tower-execution-temporal "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/execution_temporal.tower" "${triple}"
    --entry-only execution_temporal_tests)
  tower_runtime_object(tower-execution-attributes "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/syntax_live_attributes.tower" "${triple}")
  tower_runtime_object(tower-execution-filter "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_filter_edits.tower" "${triple}")
  tower_runtime_object(tower-execution-meaning "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/execution_meaning.tower" "${triple}")
  get_target_property(sources tower SOURCES)
  list(REMOVE_ITEM sources "${CMAKE_CURRENT_BINARY_DIR}/tower-driver.o")
  get_target_property(libraries tower LINK_LIBRARIES)
  add_executable(tower-execution-tests ${sources} "${tower-execution-tests_OBJECT}" "${tower-execution-meaning_OBJECT}"
    "${tower-execution-filter_OBJECT}" "${tower-execution-attributes_OBJECT}" "${tower-execution-temporal_OBJECT}")
  set_target_properties(tower-execution-tests PROPERTIES LINKER_LANGUAGE CXX)
  target_compile_options(tower-execution-tests PRIVATE -fno-exceptions)
  target_link_libraries(tower-execution-tests PRIVATE ${libraries})
  enable_testing()
  if(NOT CMAKE_CROSSCOMPILING)
    foreach(mode IN ITEMS interpret interpret-fast)
      add_test(NAME tower-temporal-oracles-${mode} COMMAND tower
        "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_oracles/worked_examples.tower"
        --jobs 1 "--${mode}" --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
        --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
      set_tests_properties(tower-temporal-oracles-${mode} PROPERTIES LABELS "native;focused;temporal" TIMEOUT 90)
    endforeach()
  endif()
  if(NOT CMAKE_CROSSCOMPILING AND CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
    set(selector_source "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/strict_float_selector.tower")
    set(selector_package "${CMAKE_CURRENT_BINARY_DIR}/strict_float_selector.towerbc")
    set(run_selector sh -c [=[printf 402 | "$@"]=] sh "$<TARGET_FILE:tower>")
    set(selector_args "${selector_source}" --jobs 1)
    add_test(NAME tower-strict-float-selector-encode COMMAND tower "${selector_source}"
      --jobs 1 --emit bytecode -o "${selector_package}")
    add_test(NAME tower-strict-float-selector-graph COMMAND ${run_selector} ${selector_args} --interpret)
    add_test(NAME tower-strict-float-selector-fast COMMAND ${run_selector} ${selector_args} --interpret-fast)
    add_test(NAME tower-strict-float-selector-fast-raw COMMAND ${run_selector} ${selector_args} --interpret-fast --no-optimize)
    add_test(NAME tower-strict-float-selector-reload COMMAND ${run_selector} "${selector_package}" --jobs 1)
    set_tests_properties(tower-strict-float-selector-encode PROPERTIES FIXTURES_SETUP strict_float_package)
    set_tests_properties(tower-strict-float-selector-reload PROPERTIES FIXTURES_REQUIRED strict_float_package)
    foreach(mode IN ITEMS encode graph fast fast-raw reload)
      set_tests_properties(tower-strict-float-selector-${mode} PROPERTIES LABELS "native;focused" TIMEOUT 90)
    endforeach()
  endif()
  if(NOT CMAKE_CROSSCOMPILING AND NOT TOWER_SANITIZER AND triple MATCHES "^x86_64-.*linux.*gnu")
    # Keep the strict growth measurement outside the bootstrap semantic budget
    # of the execution driver. Run it explicitly on an idle executor.
    set(growth "${CMAKE_CURRENT_BINARY_DIR}/tower_temporal_growth.tower")
    file(GENERATE OUTPUT "${growth}" CONTENT "${io_source}import tests.temporal_opcode_growth;\n")
    tower_runtime_object(temporal-growth "${growth}" "${triple}")
    add_executable(tower-temporal-growth EXCLUDE_FROM_ALL ${sources} "${temporal-growth_OBJECT}"
      "${tower-execution-filter_OBJECT}" "${tower-execution-meaning_OBJECT}")
    set_target_properties(tower-temporal-growth PROPERTIES LINKER_LANGUAGE CXX)
    target_link_libraries(tower-temporal-growth PRIVATE ${libraries})
    set(scans "${CMAKE_CURRENT_BINARY_DIR}/compiler_source_scans.tower")
    file(GENERATE OUTPUT "${scans}" CONTENT "${source}import tests.compiler_source_repair.scan_checks;\n")
    tower_runtime_object(compiler-source-scans "${scans}" "${triple}")
    add_executable(tower-compiler-source-scans ${sources} "${compiler-source-scans_OBJECT}")
    set_target_properties(tower-compiler-source-scans PROPERTIES LINKER_LANGUAGE CXX)
    target_link_libraries(tower-compiler-source-scans PRIVATE ${libraries})
    add_test(NAME tower-compiler-source-opcodes COMMAND tower-compiler-source-scans "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
    set_tests_properties(tower-compiler-source-opcodes PROPERTIES TIMEOUT 90 LABELS "native;focused;temporal")
    # Use the ordinary execution driver platform, full interpreter and native workers.
    set(platform "${CMAKE_CURRENT_BINARY_DIR}/tower_execution_platform.tower")
    file(GENERATE OUTPUT "${platform}" CONTENT "${source}import tests.execution_support;\n")
    tower_runtime_object(execution-platform "${platform}" "${triple}")
    add_library(tower-execution-services SHARED ${sources} "${execution-platform_OBJECT}" "${tower-execution-meaning_OBJECT}")
    set_target_properties(tower-execution-services PROPERTIES LINKER_LANGUAGE CXX)
    target_link_libraries(tower-execution-services PRIVATE ${libraries})
    target_link_options(tower-execution-services PRIVATE "LINKER:-z,defs")
    tower_guest_runtime(native-test "${triple}" posix ON UNINSTRUMENTED)
    tower_selected_test_count("${triple}")
    set(diff_suite "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/library/temporal_source_diff_test.tower")
    add_test(NAME tower-temporal-source-diff COMMAND tower-selected-test-count
      "9 tests passed for ${diff_suite}" "$<TARGET_FILE:tower>" --test "${diff_suite}"
      --jobs 1 --test-details --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
    set_tests_properties(tower-temporal-source-diff PROPERTIES LABELS "native;focused;temporal" TIMEOUT 120)
    set(file_dir "${CMAKE_CURRENT_BINARY_DIR}/temporal-file")
    file(MAKE_DIRECTORY "${file_dir}")
    tower_platform_tests("${CMAKE_CURRENT_SOURCE_DIR}" "${CMAKE_CURRENT_BINARY_DIR}/platform-tests")
    add_test(NAME tower-temporal-file-compile COMMAND tower
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_file_checks.tower" --jobs 1
      --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower"
      --cc "${CMAKE_C_COMPILER}" --emit exe -o "${file_dir}/checks")
    set_tests_properties(tower-temporal-file-compile PROPERTIES FIXTURES_SETUP temporal_file)
    add_test(NAME tower-temporal-file-repair COMMAND "${file_dir}/checks")
    set_tests_properties(tower-temporal-file-repair PROPERTIES FIXTURES_REQUIRED temporal_file
      ENVIRONMENT "TEMPORAL_FILE=${file_dir}/input.bin")
    set_tests_properties(tower-temporal-file-compile tower-temporal-file-repair PROPERTIES
      LABELS "native;focused;temporal" TIMEOUT 120)
    # Optimization must not remove code that reads module storage before a write.
    foreach(level IN ITEMS optimized unoptimized)
      set(level_option "")
      if(level STREQUAL "unoptimized")
        set(level_option --no-optimize)
      endif()
      set(product "${file_dir}/unwritten-${level}")
      add_test(NAME tower-unwritten-module-variables-${level}-compile COMMAND tower
        "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/unwritten_module_variables.tower" --jobs 1 ${level_option}
        --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower"
        --cc "${CMAKE_C_COMPILER}" --emit exe -o "${product}")
      set_tests_properties(tower-unwritten-module-variables-${level}-compile PROPERTIES
        FIXTURES_SETUP unwritten_${level})
      add_test(NAME tower-unwritten-module-variables-${level} COMMAND "${product}")
      set_tests_properties(tower-unwritten-module-variables-${level} PROPERTIES
        FIXTURES_REQUIRED unwritten_${level} PASS_REGULAR_EXPRESSION "^0\n$")
      set_tests_properties(tower-unwritten-module-variables-${level}-compile
        tower-unwritten-module-variables-${level} PROPERTIES LABELS "native;focused" TIMEOUT 120)
    endforeach()
    add_test(NAME tower-temporal-fare-compile COMMAND tower
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/examples/temporal_receipt/checks.tower" --jobs 1
      --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower"
      --cc "${CMAKE_C_COMPILER}" --emit exe -o "${file_dir}/fare-checks")
    set_tests_properties(tower-temporal-fare-compile PROPERTIES FIXTURES_SETUP temporal_fare)
    add_test(NAME tower-temporal-fare-receipts COMMAND "${file_dir}/fare-checks")
    set_tests_properties(tower-temporal-fare-receipts PROPERTIES FIXTURES_REQUIRED temporal_fare)
    set_tests_properties(tower-temporal-fare-compile tower-temporal-fare-receipts PROPERTIES
      LABELS "native;focused;temporal" TIMEOUT 120)
    add_test(NAME tower-temporal-file-watch-compile COMMAND tower
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_file_watch_checks.tower" --jobs 1
      --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower"
      --cc "${CMAKE_C_COMPILER}" --emit exe -o "${file_dir}/watch-checks")
    set_tests_properties(tower-temporal-file-watch-compile PROPERTIES FIXTURES_SETUP temporal_file_watch)
    add_test(NAME tower-temporal-file-watch COMMAND "${file_dir}/watch-checks")
    set_tests_properties(tower-temporal-file-watch PROPERTIES FIXTURES_REQUIRED temporal_file_watch
      WORKING_DIRECTORY "${file_dir}" ENVIRONMENT "TEMPORAL_WATCH_NORMAL=1")
    set_tests_properties(tower-temporal-file-watch-compile tower-temporal-file-watch PROPERTIES
      LABELS "native;focused;temporal" TIMEOUT 120)
    add_test(NAME tower-temporal-file-pair-compile COMMAND tower
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_file_pair_checks.tower" --jobs 1
      --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower"
      --cc "${CMAKE_C_COMPILER}" --emit exe -o "${file_dir}/pair-checks")
    set_tests_properties(tower-temporal-file-pair-compile PROPERTIES FIXTURES_SETUP temporal_file_pair)
    add_test(NAME tower-temporal-file-pair COMMAND "${file_dir}/pair-checks")
    set_tests_properties(tower-temporal-file-pair PROPERTIES FIXTURES_REQUIRED temporal_file_pair
      WORKING_DIRECTORY "${file_dir}")
    set_tests_properties(tower-temporal-file-pair-compile tower-temporal-file-pair PROPERTIES
      LABELS "native;focused;temporal" TIMEOUT 120)
    add_test(NAME tower-temporal-property-inspector-compile COMMAND tower
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_property_inspector.tower" --jobs 1
      --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower"
      --cc "${CMAKE_C_COMPILER}" --emit exe -o "${file_dir}/property-inspector")
    set_tests_properties(tower-temporal-property-inspector-compile PROPERTIES FIXTURES_SETUP temporal_property_inspector)
    add_test(NAME tower-temporal-property-inspector COMMAND "${CMAKE_COMMAND}" -E env
      --unset=INSPECTOR_MODE "${file_dir}/property-inspector")
    set_tests_properties(tower-temporal-property-inspector PROPERTIES FIXTURES_REQUIRED temporal_property_inspector)
    set_tests_properties(tower-temporal-property-inspector-compile tower-temporal-property-inspector PROPERTIES
      LABELS "native;focused;temporal" TIMEOUT 120)
    tower_guest_runtime(native-test-libc "${triple}" posix ON UNINSTRUMENTED)
    get_property(byte_guest GLOBAL PROPERTY TOWER_GUEST_native-test-libc_OBJECT)
    set(byte_suite "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_byte_contract.tower")
    add_test(NAME tower-temporal-byte-contract COMMAND tower-selected-test-count
      "6 tests passed for ${byte_suite}" "$<TARGET_FILE:tower>" --test "${byte_suite}"
      --jobs 1 --test-details --test-native-runtime "${byte_guest}"
      --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
    set_tests_properties(tower-temporal-byte-contract PROPERTIES LABELS "native;focused;temporal" TIMEOUT 120)
    get_property(history_runtime GLOBAL PROPERTY TOWER_GUEST_host-library_OBJECT)
    foreach(fixture IN ITEMS history remove insert)
      tower_runtime_object(temporal-${fixture}-fixture "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_${fixture}.tower" "${triple}")
      add_executable(tower-temporal-${fixture}-tests "${temporal-${fixture}-fixture_OBJECT}" "${history_runtime}")
      set_target_properties(tower-temporal-${fixture}-tests PROPERTIES LINKER_LANGUAGE C)
      add_test(NAME tower-temporal-${fixture} COMMAND tower-temporal-${fixture}-tests)
    endforeach()
    add_test(NAME tower-temporal-history-allocation
      COMMAND sh -c [=[ulimit -v 81920 && exec "$1" allocation]=] sh "$<TARGET_FILE:tower-temporal-history-tests>")
    set_tests_properties(tower-temporal-history tower-temporal-remove tower-temporal-insert tower-temporal-history-allocation
      PROPERTIES LABELS "native;focused;temporal" TIMEOUT 60)
    tower_guest_runtime(execution-test "${triple}" posix ON UNINSTRUMENTED)
    get_property(execution_guest GLOBAL PROPERTY TOWER_GUEST_execution-test_OBJECT)
    add_dependencies(tower-execution-tests tower-execution-services tower-guest-execution-test tower-guest-native-test tower-guest-native-test-libc tower-selected-test-count)
    set(execution_services --test-native-runtime "${execution_guest}" --link "$<TARGET_FILE:tower-execution-services>"
      --link "-Wl,-rpath,$<TARGET_FILE_DIR:tower-execution-services>")
    # Owner selection includes dependency tests for decimal formatting, work
    # budgets, temporal regions, stdin and source diffs. Body tests also reach
    # the complete semantic lifecycle matrix.
    tower_native_test_selections(module-body-type module_body_type_checks "24 tests" "2 tests" ${execution_services})
    tower_native_test_selections(retained-sources retained_sources "23 tests" "1 test" ${execution_services})
    tower_native_test_selections(comptime-aggregate comptime_aggregate_checks "33 tests" "10 tests" ${execution_services})
    tower_native_test_selections(declaration-attribute declaration_attribute_checks "31 tests" "8 tests" ${execution_services})
    tower_native_test_selections(semantic-lifecycle semantic_lifecycle_checks "8 tests" "1 test" ${execution_services})
    foreach(jobs IN ITEMS 1 4)
      # These standalone selections include native compilation. The owner
      # cases below also run 42 lifecycle cases at both widths with 1/4 jobs.
      set_tests_properties(tower-semantic-lifecycle-owner-jobs-${jobs} tower-semantic-lifecycle-direct-jobs-${jobs}
        tower-comptime-aggregate-owner-jobs-${jobs} tower-declaration-attribute-owner-jobs-${jobs}
        PROPERTIES TIMEOUT 480)
      set_tests_properties(tower-module-body-type-owner-jobs-${jobs} tower-module-body-type-direct-jobs-${jobs}
        tower-comptime-aggregate-direct-jobs-${jobs} tower-declaration-attribute-direct-jobs-${jobs}
        tower-retained-sources-owner-jobs-${jobs} tower-retained-sources-direct-jobs-${jobs}
        PROPERTIES TIMEOUT 120)
      set_tests_properties(tower-semantic-lifecycle-owner-jobs-${jobs} tower-semantic-lifecycle-direct-jobs-${jobs}
        tower-module-body-type-owner-jobs-${jobs} tower-module-body-type-direct-jobs-${jobs}
        tower-comptime-aggregate-owner-jobs-${jobs} tower-comptime-aggregate-direct-jobs-${jobs}
        tower-declaration-attribute-owner-jobs-${jobs} tower-declaration-attribute-direct-jobs-${jobs}
        tower-retained-sources-owner-jobs-${jobs} tower-retained-sources-direct-jobs-${jobs}
        PROPERTIES WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
    endforeach()
  endif()
  add_test(NAME tower-execution COMMAND tower-execution-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
  add_test(NAME tower-stronghold-lifetimes COMMAND tower-execution-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" stronghold-lifetimes)
  set_tests_properties(tower-stronghold-lifetimes PROPERTIES TIMEOUT 30 LABELS "native;focused")
  add_test(NAME tower-graph-temporal COMMAND tower-execution-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" graph-temporal)
  add_test(NAME tower-temporal-opcodes COMMAND tower-execution-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" temporal-opcodes)
  foreach(suite IN ITEMS heap-opcodes heap-retirement heap-fast heap-fast-retirement)
    add_test(NAME tower-temporal-${suite} COMMAND tower-execution-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" "${suite}")
    set_tests_properties(tower-temporal-${suite} PROPERTIES TIMEOUT 90 LABELS "native;focused;temporal")
  endforeach()
  set_tests_properties(tower-graph-temporal tower-temporal-opcodes PROPERTIES TIMEOUT 90 LABELS "native;focused;temporal")
  add_test(NAME tower-forward-references COMMAND tower-execution-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" forward-references)
  set_tests_properties(tower-forward-references PROPERTIES TIMEOUT 60 LABELS "native;focused")
  add_test(NAME tower-execution-resource-root COMMAND tower-execution-tests
    "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" floating)
  set_tests_properties(tower-execution-resource-root PROPERTIES
    WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
  foreach(pointer_bytes IN ITEMS 4 8)
    add_test(NAME "tower-canonical-pointer-order-${pointer_bytes}" COMMAND tower-execution-tests
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" backend-pointer-execute
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/backend_pointer_order.tower" "${pointer_bytes}")
    set_tests_properties("tower-canonical-pointer-order-${pointer_bytes}" PROPERTIES
      TIMEOUT 180 LABELS "native;backend;focused")
    add_test(NAME "tower-signed-pointer-order-${pointer_bytes}" COMMAND tower-execution-tests
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" backend-signed-pointer
      "${CMAKE_CURRENT_BINARY_DIR}/signed_pointer_${pointer_bytes}.tower" "${pointer_bytes}")
    set_tests_properties("tower-signed-pointer-order-${pointer_bytes}" PROPERTIES
      TIMEOUT 180 LABELS "native;backend;focused")
    add_test(NAME "tower-canonical-constant-address-${pointer_bytes}" COMMAND tower-execution-tests
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding" backend-pointer-execute
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/backend_constant_address.tower" "${pointer_bytes}")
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
          # The typed context reaches budget, graph, stack and temporal region (5 + 8 + 2 + 2).
          set(summary "18 tests")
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
    set(temporal_input "${CMAKE_CURRENT_BINARY_DIR}/tower_temporal_execution.tower")
    file(GENERATE OUTPUT "${temporal_input}" CONTENT "${source}import tests.temporal_execution;\n")
    tower_runtime_object(temporal-execution "${temporal_input}" "${triple}")
    add_executable(tower-temporal-execution-tests ${sources} "${temporal-execution_OBJECT}")
    set_target_properties(tower-temporal-execution-tests PROPERTIES LINKER_LANGUAGE CXX)
    target_link_libraries(tower-temporal-execution-tests PRIVATE ${libraries})
    foreach(hook IN ITEMS load store move)
      target_link_options(tower-temporal-execution-tests PRIVATE "-Wl,--export-dynamic-symbol=temporal_record_${hook}")
    endforeach()
    foreach(engine IN ITEMS graph fast)
      foreach(mode IN ITEMS check check32 program owner)
        add_test(NAME tower-temporal-entry-${engine}-${mode} COMMAND tower-temporal-execution-tests
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding"
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_entry_guest.tower" "${engine}" "${mode}")
        set_tests_properties(tower-temporal-entry-${engine}-${mode} PROPERTIES
          LABELS "native;focused;temporal" TIMEOUT 90)
      endforeach()
    endforeach()
    set(program_dir "${CMAKE_CURRENT_BINARY_DIR}/temporal-program")
    file(MAKE_DIRECTORY "${program_dir}")
    add_test(NAME tower-temporal-entry-native-program COMMAND bash
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_live_edits/lower_programs.sh"
      "$<TARGET_FILE:tower-temporal-execution-tests>" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding"
      "$<TARGET_FILE:tower>" "${CMAKE_C_COMPILER}")
    set_tests_properties(tower-temporal-entry-native-program PROPERTIES FIXTURES_SETUP temporal_program_modules
      WORKING_DIRECTORY "${program_dir}" LABELS "native;focused;temporal" TIMEOUT 180)
    find_program(TOWER_DRIVER_CLANG NAMES clang-19 clang REQUIRED)
    add_test(NAME tower-temporal-native-code-edit-receipts COMMAND bash
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/examples/temporal_receipt/run_native_code_edits.sh"
      "$<TARGET_FILE:tower>" "${TOWER_DRIVER_CLANG}")
    set_tests_properties(tower-temporal-native-code-edit-receipts PROPERTIES FIXTURES_REQUIRED temporal_program_modules
      WORKING_DIRECTORY "${program_dir}" LABELS "native;focused;temporal" TIMEOUT 90)
    add_test(NAME tower-temporal-entry-native-owner COMMAND tower-temporal-execution-tests
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding"
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_entry_guest.tower" native owner)
    set_tests_properties(tower-temporal-entry-native-owner PROPERTIES FIXTURES_REQUIRED temporal_program_modules
      WORKING_DIRECTORY "${program_dir}" LABELS "native;focused;temporal" TIMEOUT 90)
    # The measurement owns a Linux x64 getrusage ABI. Keep it outside the
    # portable execution runner and reuse this same production link closure.
    set(profile_input "${CMAKE_CURRENT_BINARY_DIR}/tower_type_reachability_profile.tower")
    file(GENERATE OUTPUT "${profile_input}" CONTENT "${source}import tests.type_reachability_profile;\n")
    tower_runtime_object(tower-type-reachability-profile "${profile_input}" "${triple}")
    add_executable(tower-type-reachability-profile EXCLUDE_FROM_ALL
      ${sources} "${tower-type-reachability-profile_OBJECT}" "${tower-execution-meaning_OBJECT}")
    set_target_properties(tower-type-reachability-profile PROPERTIES LINKER_LANGUAGE CXX)
    target_link_libraries(tower-type-reachability-profile PRIVATE ${libraries})
    add_custom_target(tower-measure-type-reachability
      COMMAND "$<TARGET_FILE:tower-type-reachability-profile>" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding"
      DEPENDS tower-type-reachability-profile USES_TERMINAL VERBATIM)
  endif()
endfunction()
