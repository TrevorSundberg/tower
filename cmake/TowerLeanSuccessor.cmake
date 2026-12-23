# File and process transport for the independent checker comparison.
function(run_lean_step output expected)
  execute_process(COMMAND ${ARGN} OUTPUT_FILE "${output}"
    RESULT_VARIABLE status ERROR_VARIABLE detail)
  if(NOT status STREQUAL expected)
    file(READ "${output}" report LIMIT 2048)
    message(FATAL_ERROR "Unexpected exit ${status} from ${ARGN}\n${detail}\n${report}")
  endif()
endfunction()

run_lean_step(Successor.lean 0 "${EXAMPLE}")
run_lean_step(Successor.out 0 "${LEAN}" -o Successor.olean Successor.lean)
file(READ Successor.out report)
string(STRIP "${report}" report)
if(NOT report STREQUAL "'two_is_next' does not depend on any axioms")
  message(FATAL_ERROR "Unexpected axiom report: ${report}")
endif()
run_lean_step(Successor.ndjson 0 "${CMAKE_COMMAND}" -E env
  "LEAN_PATH=${CMAKE_CURRENT_BINARY_DIR}" "${EXPORTER}" Successor -- two_is_next)
run_lean_step(Changed.ndjson 0 "${MUTATE}" Successor.ndjson)
run_lean_step(Missing.tower.out 1 "${CMAKE_COMMAND}" -E env
  "IN=Successor.ndjson" "TOWER_LEAN_JOBS=4" "${CHECKER}" --require-theorems two_is_next Loan.missing)
foreach(file IN ITEMS Successor Changed)
  set(status 0)
  if(file STREQUAL Changed)
    set(status 1)
  endif()
  foreach(jobs IN ITEMS 1 4)
    run_lean_step("${file}.${jobs}.tower.out" "${status}" "${CMAKE_COMMAND}" -E env
      "IN=${file}.ndjson" "TOWER_LEAN_JOBS=${jobs}" "${CHECKER}" --require-theorems two_is_next)
  endforeach()
  execute_process(COMMAND "${CMAKE_COMMAND}" -E compare_files
    "${file}.1.tower.out" "${file}.4.tower.out" COMMAND_ERROR_IS_FATAL ANY)
  run_lean_step("${file}.lean.out" "${status}" "${ORACLE}" --from-export "${file}.ndjson")
endforeach()
