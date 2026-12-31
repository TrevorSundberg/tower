if(TOWER_WORK_TESTS AND TOWER_NATIVE AND CMAKE_SYSTEM_NAME STREQUAL "Linux")
  get_property(work_triple GLOBAL PROPERTY TOWER_COMPILER_TRIPLE)
  tower_guest_runtime(work-tests "${work_triple}" posix OFF)
  get_property(work_runtime GLOBAL PROPERTY TOWER_GUEST_work-tests_OBJECT)
  set(work_objects)
  foreach(unit IN ITEMS tests/work_pool host/work_linux host/work_dispatch)
    string(REPLACE "/" "_" work_name "${unit}")
    tower_runtime_object(${work_name} "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/${unit}.tower" "${work_triple}")
    list(APPEND work_objects "${${work_name}_OBJECT}")
  endforeach()
  add_executable(tower-work-tests ${work_objects} "${work_runtime}")
  set_target_properties(tower-work-tests PROPERTIES LINKER_LANGUAGE C)
  find_package(Threads REQUIRED)
  target_link_libraries(tower-work-tests PRIVATE Threads::Threads ${CMAKE_DL_LIBS})
  target_link_options(tower-work-tests PRIVATE -Wl,--export-dynamic-symbol=work_thread_entry)
  if(TOWER_SANITIZER STREQUAL "thread")
    message(STATUS "TSan fixture link driver: ${CMAKE_C_COMPILER} (${CMAKE_C_COMPILER_VERSION})")
    target_link_options(tower-work-tests PRIVATE "LINKER:-Map,${CMAKE_CURRENT_BINARY_DIR}/tower-work-tests.map")
  endif()
  enable_testing()
  add_test(NAME tower-worker-overlap COMMAND tower-work-tests)
  set_tests_properties(tower-worker-overlap PROPERTIES TIMEOUT 30 SKIP_RETURN_CODE 77)

  # Share the ordinary object/runtime rules so sanitizer mode covers these fixtures too.
  # They take threads and signals from the transport that is linked with them.
  if(work_triple MATCHES "^x86_64-.*linux")
    include("${CMAKE_CURRENT_LIST_DIR}/TowerRowTests.cmake")
    tower_row_tests("${work_triple}")
    tower_runtime_object(temporal-pool-fixture
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_history_pool.tower" "${work_triple}" SOURCE)
    tower_runtime_object(temporal-handoff-fixture
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_handoff.tower" "${work_triple}" SOURCE)
    foreach(unit IN ITEMS host/work_barrier_linux host/clock_linux)
      string(REPLACE "/" "_" work_name "${unit}")
      tower_runtime_object(${work_name} "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/${unit}.tower" "${work_triple}")
    endforeach()
    foreach(fixture IN ITEMS pool handoff)
      set(target tower-temporal-${fixture}-tests)
      add_executable(${target} "${temporal-${fixture}-fixture_OBJECT}" "${work_runtime}"
        "${host_work_linux_OBJECT}" "${host_work_dispatch_OBJECT}" "${host_clock_linux_OBJECT}")
      set_target_properties(${target} PROPERTIES LINKER_LANGUAGE C)
      target_link_libraries(${target} PRIVATE Threads::Threads ${CMAKE_DL_LIBS})
      target_link_options(${target} PRIVATE -Wl,--export-dynamic-symbol=work_thread_entry)
    endforeach()
    foreach(lanes IN ITEMS 1 2 4)
      add_test(NAME tower-temporal-handoff-${lanes} COMMAND tower-temporal-handoff-tests ${lanes} overlap)
      add_test(NAME tower-temporal-pool-${lanes} COMMAND tower-temporal-pool-tests ${lanes} small overlap)
      set_tests_properties(tower-temporal-pool-${lanes} tower-temporal-handoff-${lanes}
        PROPERTIES TIMEOUT 60 SKIP_RETURN_CODE 77 LABELS "native;focused;temporal")
    endforeach()
    add_test(NAME tower-temporal-pool-drain COMMAND tower-temporal-pool-tests 4 small drain)
    set_tests_properties(tower-temporal-pool-drain PROPERTIES TIMEOUT 60 SKIP_RETURN_CODE 77 LABELS "native;focused;temporal")

    tower_runtime_object(work-dispatch-transport
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/host/work_linux.tower" "${work_triple}"
      work_signal_open __real_work_signal_open)
    # Observe shutdown only in the dispatch fixture. The semantic tests
    # share the ordinary one-shot allocation fault, without these wrappers.
    tower_runtime_object(work-close-transport
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/host/work_linux.tower" "${work_triple}"
      work_signal_open __real_work_signal_open
      work_signal_post __real_work_signal_post
      work_thread_close __real_work_thread_close)
    # The public linker accepts objects. Apply GNU --wrap to the production
    # transport's undefined references before either test entry links it.
    set(affinity_transport "${CMAKE_CURRENT_BINARY_DIR}/work_linux_affinity_wrapped.o")
    add_custom_command(OUTPUT "${affinity_transport}"
      COMMAND "${CMAKE_LINKER}" -r --wrap=sched_getaffinity --wrap=__errno_location
        --wrap=compiler_buffer_allocate --wrap=compiler_buffer_free
        "${host_work_linux_OBJECT}" -o "${affinity_transport}"
      DEPENDS "${host_work_linux_OBJECT}" VERBATIM)

    tower_runtime_object(work-arena-link-provider
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/library/work_arena.tower" "${work_triple}")

    function(tower_work_fixture unit profile)
      string(REPLACE "_" "-" target "tower-${unit}-tests")
      set(fixture_input "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/${unit}.tower")
      set(fixture_mode)
      if(unit MATCHES "^(work_ready|work_arena|work_arena_linkage|entity_component_layout|work_buffer|work_signal_observe|tool_output_identity)$")
        set(fixture_input "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/${unit}_main.tower")
      elseif(unit MATCHES "^work_linux_affinity(_faults)?$" OR unit STREQUAL "work_dispatch_result" OR unit STREQUAL "entity_attach_leases"
          OR unit MATCHES "^entity_page_(reuse|property)$")
        set(fixture_input "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/${unit}_main.tower")
        set(fixture_mode SOURCE)
      endif()
      tower_runtime_object(${target} "${fixture_input}" "${work_triple}" ${fixture_mode})
      set(fixture_objects "${${target}_OBJECT}")
      if(unit MATCHES "^(work_signal_observe|work_kernel_|work_(buffer|arena)_(shared|profile)$|work_(budget_shared|schedule_budget)$|entity_(stage_concurrent|component_budget)$)")
        list(APPEND fixture_objects "${host_work_linux_OBJECT}" "${host_work_dispatch_OBJECT}")
      endif()
      if(unit STREQUAL "work_kernel_admission")
        list(APPEND fixture_objects "${host_work_barrier_linux_OBJECT}")
      elseif(unit STREQUAL "work_arena_linkage")
        list(APPEND fixture_objects "${work-arena-link-provider_OBJECT}")
      elseif(unit STREQUAL "entity_create_result")
        list(APPEND fixture_objects "${entity-create-provider_OBJECT}" "${host_memory_OBJECT}")
      elseif(unit STREQUAL "work_dispatch_result")
        list(APPEND fixture_objects "${work-close-transport_OBJECT}" "${host_work_dispatch_OBJECT}")
      elseif(unit STREQUAL "work_linux_affinity_faults")
        list(APPEND fixture_objects "${affinity_transport}")
      endif()
      add_executable(${target} ${fixture_objects} "${work_runtime}")
      set_target_properties(${target} PROPERTIES LINKER_LANGUAGE C)
      target_link_libraries(${target} PRIVATE Threads::Threads ${CMAKE_DL_LIBS})
      if(unit MATCHES "^(work_budget_shared|work_kernel_|work_(buffer|arena)_(shared|profile)$|entity_(stage_concurrent|component_budget)$|work_(dispatch_result|schedule_budget)$|work_linux_affinity$)")
        target_link_options(${target} PRIVATE -Wl,--export-dynamic-symbol=work_thread_entry)
      endif()
      if(unit STREQUAL "work_kernel_admission")
        target_link_options(${target} PRIVATE -Wl,--export-dynamic-symbol=admission_named_entry)
      elseif(unit STREQUAL "work_signal_observe")
        target_link_options(${target} PRIVATE -Wl,--export-dynamic-symbol=signal_observer_entry)
      endif()
      if(profile)
        set_target_properties(${target} PROPERTIES EXCLUDE_FROM_ALL TRUE)
        string(REPLACE "_" "-" measurement "tower-measure-${unit}")
        add_custom_target(${measurement}
          COMMAND "$<TARGET_FILE:${target}>" ${ARGN} DEPENDS ${target} USES_TERMINAL VERBATIM)
      elseif(unit STREQUAL "work_signal_observe")
        foreach(mode IN ITEMS try wait)
          add_test(NAME ${target}-${mode} COMMAND ${target} ${mode})
          set_tests_properties(${target}-${mode} PROPERTIES TIMEOUT 30)
        endforeach()
      else()
        add_test(NAME ${target} COMMAND ${target})
        set_tests_properties(${target} PROPERTIES TIMEOUT 30)
      endif()
    endfunction()
    foreach(unit IN ITEMS work_ready work_budget work_budget_shared work_kernel_admission tool_output_identity work_signal_observe work_linux_affinity work_linux_affinity_faults entity_stage_concurrent entity_stage_result entity_page_reuse entity_page_property entity_stage_reentrant entity_attach_leases work_buffer work_buffer_shared work_arena work_arena_shared work_arena_linkage work_dispatch_result work_constructor_budget work_schedule_budget entity_component_budget entity_component_layout)
      tower_work_fixture(${unit} OFF)
    endforeach()
    # Linux x64 clock/rusage microbenchmarks check their outputs but have no
    # timing pass threshold and run only when explicitly requested.
    foreach(unit IN ITEMS work_select work_budget_profile work_kernel_overhead work_kernel_profile)
      tower_work_fixture(${unit} ON)
    endforeach()
    tower_work_fixture(work_buffer_profile ON budget 1)
    tower_work_fixture(work_arena_profile ON arena16 1 large)
    # Explicitly requested accounting gate: current raw descriptors bypass the
    # finite ledger. Keep that failure separate from the passing census/profile.
    tower_work_fixture(entity_accounting ON profile)
    tower_work_fixture(entity_locality ON layout mixed direct)
    add_custom_target(tower-check-entity-accounting-cap
      COMMAND "$<TARGET_FILE:tower-entity-accounting-tests>" cap
      DEPENDS tower-entity-accounting-tests USES_TERMINAL VERBATIM)
  endif()
  set(target_once_objects)
  tower_target_registry_runtime("${work_triple}")
  get_property(target_registry_runtime GLOBAL PROPERTY TOWER_TARGET_REGISTRY_RUNTIME)
  tower_runtime_object(tests_target_once_main "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/target_once_main.tower" "${work_triple}" SOURCE)
  tower_runtime_object(backend_target_once_linux "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/backend/target_once_linux.tower" "${work_triple}")
  list(APPEND target_once_objects "${tests_target_once_main_OBJECT}" "${backend_target_once_linux_OBJECT}")
  add_executable(tower-target-once-tests ${target_once_objects}
    "${target_registry_runtime}"
    "${CMAKE_CURRENT_BINARY_DIR}/host_work_linux.o" "${CMAKE_CURRENT_BINARY_DIR}/host_work_dispatch.o" "${work_runtime}")
  set_target_properties(tower-target-once-tests PROPERTIES LINKER_LANGUAGE C)
  target_link_libraries(tower-target-once-tests PRIVATE Threads::Threads ${CMAKE_DL_LIBS})
  target_link_options(tower-target-once-tests PRIVATE
    -Wl,--export-dynamic-symbol=work_thread_entry -Wl,--export-dynamic-symbol=backend_register_targets)
  add_test(NAME tower-target-registry-once COMMAND tower-target-once-tests)
  set_tests_properties(tower-target-registry-once PROPERTIES TIMEOUT 30 SKIP_RETURN_CODE 77)
  include("${CMAKE_CURRENT_LIST_DIR}/TowerWorkPolicyTests.cmake")
  if(work_triple MATCHES "^x86_64-.*linux")
    tower_work_fixture(entity_create_result OFF)
  endif()
  if(TOWER_SANITIZER STREQUAL "thread")
    # Deliberately invalid sensitivity control: explicit target only, never an
    # ordinary passing CTest. The unchanged probe needs the buffer provider.
    tower_guest_runtime(sanitizer-race "${work_triple}" posix ON)
    get_property(race_runtime GLOBAL PROPERTY TOWER_GUEST_sanitizer-race_OBJECT)
    tower_runtime_object(sanitizer-race-probe
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/sanitizer_race_probe.tower" "${work_triple}" SOURCE)
    add_executable(tower-sanitizer-race-control EXCLUDE_FROM_ALL
      "${sanitizer-race-probe_OBJECT}" "${host_memory_OBJECT}" "${race_runtime}")
    set_target_properties(tower-sanitizer-race-control PROPERTIES LINKER_LANGUAGE C)
    target_link_libraries(tower-sanitizer-race-control PRIVATE Threads::Threads ${CMAKE_DL_LIBS})
    target_link_options(tower-sanitizer-race-control PRIVATE -Wl,--export-dynamic-symbol=work_thread_entry)
  endif()
  if(NOT CMAKE_CROSSCOMPILING AND NOT TOWER_SANITIZER AND work_triple MATCHES "^x86_64-.*linux.*gnu")
    # Work-policy registration supplies the public native-test guest and count checker.
    get_property(work_guest GLOBAL PROPERTY TOWER_GUEST_native-test_OBJECT)
    set(work_guest_args --test-native-runtime "${work_guest}")
    set(work_transport --link "${host_work_linux_OBJECT}" --link "${host_work_dispatch_OBJECT}")
    set(work_allocator "${CMAKE_CURRENT_BINARY_DIR}/runtime-allocate.o")
    add_custom_target(tower-work-native-test-support DEPENDS "${work_allocator}"
      tower-guest-native-test tower-selected-test-count)
    function(tower_work_native_selections suite unit owner_summary direct_summary)
      add_dependencies(tower-${suite}-tests tower-work-native-test-support)
      tower_native_test_selections("${suite}" "${unit}" "${owner_summary}" "${direct_summary}"
        ${ARGN} --link "${work_allocator}")
    endfunction()
    # Use the same guest libc allocator as the standalone work tests.
    tower_guest_runtime(native-test-libc "${work_triple}" posix ON UNINSTRUMENTED)
    get_property(libc_guest GLOBAL PROPERTY TOWER_GUEST_native-test-libc_OBJECT)
    foreach(suite IN ITEMS target-once tool-output-identity)
      add_dependencies(tower-${suite}-tests tower-guest-native-test-libc tower-selected-test-count)
    endforeach()
    tower_native_test_selections(tool-output-identity tool_output_identity "3 tests" "1 test"
      --test-native-runtime "${libc_guest}")
    tower_native_test_selections(target-once target_once "6 tests" "1 test"
      --test-oracle "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/target_once.expected"
      --test-native-runtime "${libc_guest}" --link "${backend_target_once_linux_OBJECT}"
      --link "${target_registry_runtime}" --link "${host_work_linux_OBJECT}" --link "${host_work_dispatch_OBJECT}"
      --link "-Wl,--export-dynamic-symbol=work_thread_entry" --link "-Wl,--export-dynamic-symbol=backend_register_targets")
    foreach(entry IN ITEMS owner direct)
      foreach(jobs IN ITEMS 1 4)
        set_tests_properties(tower-target-once-${entry}-jobs-${jobs} PROPERTIES
          SKIP_REGULAR_EXPRESSION "Target registry test requires at least two available CPUs")
      endforeach()
    endforeach()
    set(entity_success --test-oracle "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/entity_result_success.expected")
    tower_work_native_selections(entity-create-result entity_create_result_fixture "1 test" "1 test"
      ${entity_success} ${work_guest_args} --link "${entity-create-provider_OBJECT}" --link "${host_memory_OBJECT}")
    # The pool guest resolves its default callback through the Linux pthread provider.
    add_dependencies(tower-work-tests tower-work-native-test-support)
    tower_native_test_selections(work-pool work_pool_fixture "8 tests" "3 tests"
      ${work_guest_args} --link "${work_allocator}" --link "${host_work_linux_OBJECT}"
      --link "${host_work_dispatch_OBJECT}" --link "-Wl,--export-dynamic-symbol=work_thread_entry")
    tower_native_test_selections(work-order work_order "14 tests" "1 test"
      ${work_guest_args} --link "${work_allocator}")
    tower_work_native_selections(entity-component-layout entity_component_layout "9 tests" "4 tests" ${work_guest_args})
    # The component-budget owner also selects the five work-budget declarations.
    tower_work_native_selections(entity-component-budget entity_component_budget_fixture "7 tests" "2 tests"
      ${entity_success} ${work_guest_args} ${work_transport} --link "-Wl,--export-dynamic-symbol=work_thread_entry")
    # Both arena owners also discover the five budget declarations.
    tower_work_native_selections(work-arena work_arena "7 tests" "2 tests" ${work_guest_args})
    tower_work_native_selections(work-arena-linkage work_arena_linkage "6 tests" "1 test"
      ${work_guest_args} --link "${work-arena-link-provider_OBJECT}")
    tower_work_native_selections(entity-stage-concurrent entity_stage_concurrent_fixture "15 tests" "2 tests"
      ${work_guest_args} ${work_transport} --link "-Wl,--export-dynamic-symbol=work_thread_entry")
    tower_work_native_selections(entity-stage-reentrant entity_stage_reentrant_fixture "6 tests" "1 test" ${work_guest_args})
    tower_work_native_selections(entity-stage-result entity_stage_result_fixture "10 tests" "5 tests" ${work_guest_args})
    # Each guest compiles its own finalizer. Both owners also discover five budget tests.
    tower_work_native_selections(entity-page-reuse entity_page_reuse "11 tests" "6 tests" ${work_guest_args})
    tower_work_native_selections(entity-page-property entity_page_property "8 tests" "3 tests"
      --test-oracle "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/entity_page_property_x86_64.expected" ${work_guest_args})
    tower_work_native_selections(work-buffer work_buffer "8 tests" "3 tests" ${work_guest_args})
    tower_work_native_selections(work-signal-observe work_signal_observe "7 tests" "2 tests"
      ${work_guest_args} ${work_transport} --link "-Wl,--export-dynamic-symbol=work_thread_entry" --link "-Wl,--export-dynamic-symbol=signal_observer_entry")
    # Ready owner discovery includes eight graph and five budget declarations.
    tower_work_native_selections(work-ready work_ready "18 tests" "5 tests" ${work_guest_args})
    tower_work_native_selections(work-kernel-admission work_kernel_admission_fixture "6 tests" "1 test"
      ${work_guest_args} ${work_transport} --link "${host_work_barrier_linux_OBJECT}" --link "-Wl,--export-dynamic-symbol=work_thread_entry"
      --link "-Wl,--export-dynamic-symbol=admission_named_entry")
    tower_work_native_selections(work-constructor-budget work_constructor_budget_fixture "15 tests" "2 tests" ${work_guest_args})
    # Separate native guests each export their own default pool callback.
    tower_work_native_selections(work-budget-shared work_budget_shared_fixture "8 tests" "3 tests"
      ${work_guest_args} ${work_transport})
    tower_work_native_selections(work-buffer-shared work_buffer_shared_fixture "8 tests" "3 tests" ${work_guest_args} ${work_transport})
    tower_work_native_selections(work-schedule-budget work_schedule_budget_fixture "19 tests" "6 tests" ${work_guest_args} ${work_transport})
    # The attachment owner also discovers the five work-budget tests.
    tower_work_native_selections(entity-attach-leases entity_attach_leases "7 tests" "2 tests" ${work_guest_args})
    tower_work_native_selections(work-linux-affinity work_linux_affinity "6 tests" "1 test"
      ${work_guest_args} --link "-Wl,--export-dynamic-symbol=work_thread_entry")
    set(affinity_oracle "${CMAKE_CURRENT_BINARY_DIR}/work_linux_affinity_faults.stdout")
    file(GENERATE OUTPUT "${affinity_oracle}" CONTENT "412\n544\n0\n")
    add_custom_target(tower-affinity-test-support DEPENDS tower-work-native-test-support)
    tower_work_native_selections(work-linux-affinity-faults work_linux_affinity_faults "6 tests" "1 test"
      --test-oracle "${affinity_oracle}" ${work_guest_args} --link "${affinity_transport}")
    tower_work_native_selections(work-dispatch-result work_dispatch_result "8 tests" "3 tests"
      ${work_guest_args} --link "${work-close-transport_OBJECT}" --link "${host_work_dispatch_OBJECT}")
  endif()
endif()

if(TOWER_WORK_TESTS AND TOWER_BROWSER_THREADS)
  tower_runtime_object(tower-lr-budget-checks "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/lr_budget.tower" wasm32-unknown-unknown)
  target_sources(tower-browser PRIVATE "${tower-lr-budget-checks_OBJECT}")
  tower_runtime_object(tower-work-tests "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/work_pool_wasi.tower" wasm32-unknown-unknown)
  add_executable(tower-work-tests "${tower-work-tests_OBJECT}"
    "${CMAKE_CURRENT_BINARY_DIR}/runtime-allocate.o" "${CMAKE_CURRENT_BINARY_DIR}/runtime-trap.o")
  set_target_properties(tower-work-tests PROPERTIES LINKER_LANGUAGE C SUFFIX .wasm
    LINK_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/cmake/WorkImports.txt")
  target_link_options(tower-work-tests PRIVATE --tower-reactor=work-tests
    "-Wl,--allow-undefined-file=${CMAKE_CURRENT_SOURCE_DIR}/cmake/WorkImports.txt")
endif()
if(TARGET tower)
  function(tower_companion_test name fixture workers)
    add_test(NAME ${name}-${workers}
      COMMAND $<TARGET_FILE:tower> "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/${fixture}"
        --test --test-details --jobs ${workers}
        --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
        --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower" ${ARGN})
    set_tests_properties(${name}-${workers} PROPERTIES FAIL_REGULAR_EXPRESSION "0 tests selected")
  endfunction()
  add_test(NAME tower-semantic-iteration-companions
    COMMAND $<TARGET_FILE:tower> --test
      "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/compiler/semantic_iteration.tower"
      --test-details --jobs 4
      --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
      --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
  set_tests_properties(tower-semantic-iteration-companions PROPERTIES
    FAIL_REGULAR_EXPRESSION "0 tests selected")
  set(output_cases generation-layout-frontier generic-cast-inference generic-pointer-alias type-return-dependencies
    type_numeric_composition nominal_wrapper_known numeric_wrapper_minimal numeric_wrapper_known token_text hygiene syntax_holes run_blocks
    type_layout_order nested_branch_blocks many_instances)
  foreach(workers IN ITEMS 1 4)
    foreach(example IN ITEMS successor capacity)
      add_test(NAME tower-checked-${example}-${workers}
        COMMAND "${CMAKE_COMMAND}" "-DTOWER_COMPILER=$<TARGET_FILE:tower>"
          "-DTOWER_INPUT=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/examples/checked_${example}.tower"
          "-DTOWER_EXPECTED=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/examples/checked_${example}.expected"
          "-DTOWER_WORKERS=${workers}" "-DTOWER_RESOURCES=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding"
          -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/TowerTestOutput.cmake")
    endforeach()
    tower_companion_test(tower-fixture-diagnostics tests/fixture_diagnostics.tower ${workers})
    tower_companion_test(tower-borrowed-foreach tests/iteration_parallel_unit.tower ${workers})
    foreach(fixture IN ITEMS operators null_operators compound_operators)
      tower_companion_test(tower-${fixture}-owner tests/${fixture}.tower ${workers})
      tower_companion_test(tower-${fixture}-direct tests/${fixture}_test.tower ${workers})
    endforeach()
    add_test(NAME tower-parser-precedence-${workers}
      COMMAND $<TARGET_FILE:tower> --test
        "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/compiler/lr_runtime.tower"
        --test-details --jobs ${workers})
    set_tests_properties(tower-parser-precedence-${workers} PROPERTIES
      FAIL_REGULAR_EXPRESSION "0 tests selected")
    foreach(entry IN ITEMS owner direct)
      if(entry STREQUAL "owner")
        set(fixture work_graph)
        set(count 13) # Eight graph tests plus five budget tests.
      else()
        set(fixture work_graph_test)
        set(count 8)
      endif()
      set(input "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/library/${fixture}.tower")
      add_test(NAME tower-work-resume-${entry}-${workers}
        COMMAND "${CMAKE_COMMAND}" "-DTOWER_COMPILER=$<TARGET_FILE:tower>"
          "-DTOWER_INPUT=${input}" "-DTOWER_WORKERS=${workers}" "-DTOWER_RESOURCES=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding"
          "-DTOWER_TEST_SUFFIX=_test.tower" "-DTOWER_FINAL_LINE=${count} tests passed for ${input}"
          -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/TowerTestOutput.cmake")
    endforeach()

    add_test(NAME tower-counted-loops-${workers}
      COMMAND $<TARGET_FILE:tower> --test
        "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/compiler/semantic_control_test.tower"
        --test-details --jobs ${workers})
    set_tests_properties(tower-counted-loops-${workers} PROPERTIES
      FAIL_REGULAR_EXPRESSION "0 tests selected")
    add_test(NAME tower-utf8-companion-${workers}
      COMMAND $<TARGET_FILE:tower> --test --test-details --jobs ${workers}
        "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/compiler/utf8.tower")
    set_tests_properties(tower-utf8-companion-${workers} PROPERTIES
      FAIL_REGULAR_EXPRESSION "0 tests selected")
    set(location_owner "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/compiler/syntax_source_cases/snapshot.tower")
    add_test(NAME tower-source-location-${workers}
      COMMAND "${CMAKE_COMMAND}" "-DTOWER_COMPILER=$<TARGET_FILE:tower>"
        "-DTOWER_INPUT=${location_owner}" "-DTOWER_WORKERS=${workers}" "-DTOWER_RESOURCES=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding"
        "-DTOWER_TEST_SUFFIX=_test.tower" "-DTOWER_FINAL_LINE=1 test passed for ${location_owner}"
        -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/TowerTestOutput.cmake")
    tower_companion_test(tower-struct-field-values compiler/semantic_values_test.tower ${workers})
    tower_companion_test(tower-bytecode-package compiler/bytecode_package.tower ${workers})
    tower_companion_test(tower-inference-types compiler/semantic_types_test.tower ${workers})
    tower_companion_test(tower-generic-call-inference compiler/semantic_call_inference_test.tower ${workers})
    tower_companion_test(tower-decltype-lazy-body tests/decltype_lazy_body.tower ${workers})
    tower_companion_test(tower-decltype-field-types tests/decltype_type_fields.tower ${workers})
    tower_companion_test(tower-sizeof-array-bounds tests/sizeof_array_bounds.tower ${workers})
    tower_companion_test(tower-large-records tests/large_records.tower ${workers})
    tower_companion_test(tower-template-specializations compiler/generics_test.tower ${workers})
    tower_companion_test(tower-forward-bindings tests/forward.tower ${workers})
    add_test(NAME tower-semantic-defer-companion-${workers}
      COMMAND $<TARGET_FILE:tower> --test --test-details --jobs ${workers}
        "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/compiler/semantic_defer.tower"
        --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
        --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
    set_tests_properties(tower-semantic-defer-companion-${workers} PROPERTIES
      FAIL_REGULAR_EXPRESSION "0 tests selected")
    # Run these two explicit test blocks with just their own imports.
    # The owner regression above uses the default _test.tower discovery rule.
    tower_companion_test(tower-fixed-array-iteration compiler/semantic_iteration_test.tower ${workers} --test-suffix _spec.tower)
    tower_companion_test(tower-generic-body-copy-types compiler/generic_body_types_test.tower ${workers})
    tower_companion_test(tower-semantic-layout-registry compiler/semantic_layout_test.tower ${workers} --test-suffix _spec.tower)
    tower_companion_test(tower-default-initialization compiler/semantic_expressions_test.tower ${workers})
    tower_companion_test(tower-check-hooks tests/check_hooks_cases/check_hooks.tower ${workers})
    tower_companion_test(tower-shader-host library/graphics/shader_host_test.tower ${workers})
    tower_companion_test(tower-vector-storage library/vector.tower ${workers} --test-suffix _growth_test.tower)
    set(aggregate_suite "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/compiler/semantic_aggregates_test.tower")
    add_test(NAME tower-named_initialization_test-${workers}
      COMMAND "${CMAKE_COMMAND}" "-DTOWER_COMPILER=$<TARGET_FILE:tower>"
        "-DTOWER_INPUT=${aggregate_suite}" "-DTOWER_WORKERS=${workers}"
        "-DTOWER_RESOURCES=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding"
        "-DTOWER_TEST_SUFFIX=_spec.tower" "-DTOWER_FINAL_LINE=6 tests passed for ${aggregate_suite}"
        -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/TowerTestOutput.cmake")
    foreach(name IN ITEMS ${output_cases} decltype_type_fields alias_type_query_controls module_loop_queries
        module_header_capture_controls)
      string(REPLACE "-" "_" fixture "${name}")
      set(input "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/${fixture}")
      set(expected)
      if(name IN_LIST output_cases)
        set(expected "-DTOWER_EXPECTED=${input}.expected")
      endif()
      add_test(NAME tower-${name}-${workers}
        COMMAND "${CMAKE_COMMAND}"
          "-DTOWER_COMPILER=$<TARGET_FILE:tower>"
          "-DTOWER_INPUT=${input}.tower"
          "-DTOWER_WORKERS=${workers}"
          "-DTOWER_RESOURCES=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding"
          ${expected} -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/TowerTestOutput.cmake")
    endforeach()
    # glibc then overwrites freed memory, so a stale pointer into the compiler's
    # stack of open blocks is seen. Other C libraries ignore the variable.
    set_tests_properties(tower-nested_branch_blocks-${workers} PROPERTIES ENVIRONMENT "MALLOC_PERTURB_=165")
  endforeach()
endif()
