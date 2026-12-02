# Independent LR analysis/control oracle and production ownership fixtures.
get_property(lr_analysis_triple GLOBAL PROPERTY TOWER_COMPILER_TRIPLE)
tower_runtime_object(tower-lr-analysis-suite "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/lr_analysis.tower" "${lr_analysis_triple}")
target_sources(tower-parser-tests PRIVATE "${tower-lr-analysis-suite_OBJECT}")
add_test(NAME tower-lr-analysis COMMAND tower-parser-tests --suite lr-analysis)

# The reader target supplies the production parser and serial fault allocator.
if(TARGET tower-reader-test-services)
  get_property(lr_analysis_runtime GLOBAL PROPERTY TOWER_GUEST_native-test_OBJECT)
  function(tower_lr_analysis_selection selection file summary)
    tower_native_test_selection("lr-analysis-${selection}" "${file}" "${summary}" "1;4"
      --test-native-runtime "${lr_analysis_runtime}" ${ARGN} --link "$<TARGET_FILE:tower-reader-test-services>"
      --link "-Wl,-rpath,$<TARGET_FILE_DIR:tower-reader-test-services>")
  endfunction()

  # Exercise single-companion discovery and compilation at both widths.
  tower_lr_analysis_selection(direct-tree lr_tree_checks_test "3 tests")
  if(TOWER_FULL_PARSER_SELECTIONS)
    tower_lr_analysis_selection(direct-failures lr_analysis_failures_test "9 tests")
    tower_lr_analysis_selection(direct-precedence lr_precedence_checks_test "3 tests")
    tower_lr_analysis_selection(direct-comparisons lr_analysis_comparisons_test "6 tests")
    tower_lr_analysis_selection(direct-graph lr_graph_checks_test "2 tests")
    tower_lr_analysis_selection(direct-control lr_control_checks_test "1 test")
  endif()
  # 24 analysis cases plus five work_budget cases. Linking the existing grammar
  # suite resolves the exported aggregate's call without discovering grammar tests.
  tower_lr_analysis_selection(owner lr_analysis "29 tests" --link "${tower-lr-grammar-suite_OBJECT}")
endif()
