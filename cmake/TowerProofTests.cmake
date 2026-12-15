# The test driver owns a compiler world and shares the ordinary parser,
# module resolution, syntax entity and evaluator implementations.
get_property(proof_triple GLOBAL PROPERTY TOWER_COMPILER_TRIPLE)
set(proof_root "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
set(proof_examples "${proof_root}/examples/proofs")
tower_runtime_object(tower-proof-check "${proof_root}/tests/proof_check.tower" "${proof_triple}")
add_executable(tower-proof-check "${tower-proof-check_OBJECT}")
set_target_properties(tower-proof-check PROPERTIES LINKER_LANGUAGE CXX)
target_link_libraries(tower-proof-check PRIVATE tower-compiler-parser-nodes tower-compiler-semantics
  tower-compiler-entities tower-compiler-utilities tower-compiler-memory tower-parser-fixtures)
add_test(NAME tower-proof-swap COMMAND tower-proof-check --mutations
  "${proof_root}" "${proof_examples}/swap.tower")
add_test(NAME tower-proof-triangle COMMAND tower-proof-check --mutations
  "${proof_root}" "${proof_examples}/hol.tower" "${proof_examples}/triangle.tower")
add_test(NAME tower-proof-temporal COMMAND tower-proof-check --mutations
  "${proof_root}" "${proof_examples}/temporal.tower")

# The parser-only Linux CI build already owns a verified host compiler.
# Replay with that compiler, the current grammar and only the recorded bytes.
if(TARGET tower-selected-test-count)
  function(tower_contract_test name source count)
    set(entry "${proof_root}/${source}.tower")
    set(noun tests)
    if(count EQUAL 1)
      set(noun test)
    endif()
    add_test(NAME tower-contract-${name}-jobs-1 COMMAND tower-selected-test-count
      "${count} ${noun} passed for ${entry}" "${TOWER_BOOTSTRAP_COMPILER}"
      --test "${entry}" --test-details --jobs 1 --bedrock "${proof_root}/bedrock.tower"
      --foundation "${proof_root}/foundation.tower")
  endfunction()
  tower_contract_test(certificates stronghold/bounds_test 3)
  tower_contract_test(reject tests/contracts/invalid_test 11)
  tower_contract_test(sum examples/sum_contract_test 1)
  tower_contract_test(sort examples/sort_contract_test 1)
  tower_contract_test(rows examples/row_access_test 1)
  tower_contract_test(loans tests/loans/invalid_test 13)
endif()

if(proof_triple MATCHES "^x86_64-.*linux.*gnu")
  include("${CMAKE_CURRENT_LIST_DIR}/TowerRowTests.cmake")
  tower_row_tests("${proof_triple}")
endif()

# A parse error, crash or failure in the exporter cannot substitute for
# rejecting the intended proof step.
function(tower_proof_rejection name location message)
  set(bad "${proof_root}/tests/proof_invalid/${name}.tower")
  add_test(NAME tower-proof-reject-${name}
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DROOT=${proof_root}" "-DINPUTS=${ARGN}" "-DBAD=${bad}"
      "-DEXPECT=${location}: ${message}" -P "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/TowerProofReject.cmake")
endfunction()
tower_proof_rejection(wrong_projection "8:5" "Could not derive the stated claim from earlier facts"
  INVALID)
tower_proof_rejection(bad_induction "3:1" "Invalid or duplicate law"
  INVALID "${proof_examples}/triangle.tower")
tower_proof_rejection(wrong_hypothesis "8:30" "Could not establish this induction step"
  "${proof_examples}/hol.tower" INVALID)
tower_proof_rejection(stale_request "7:9" "Could not establish the temporal invariant" INVALID)

# The ordinary native suite needs no network or Lean installation. When an
# auditor is requested, a missing binary or a failed recheck is a test failure.
set(TOWER_LEAN_EXECUTABLE "" CACHE FILEPATH "Lean 4 executable for the independent proof audit")
if(TOWER_LEAN_EXECUTABLE)
  foreach(theorem IN ITEMS swap triangle_formula four_parts)
    add_test(NAME tower-proof-lean-${theorem}
      COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
        "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}" "-DTHEOREM=${theorem}"
        -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  endforeach()
endif()
