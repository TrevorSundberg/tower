# Only process and file transport lives here. The Tower exporter emits
# the theorem, the rejected alternative and the Lean axiom query.
set(inputs "${ROOT}/examples/proofs/swap.tower")
if(THEOREM STREQUAL "triangle_formula")
  set(inputs "${ROOT}/examples/proofs/hol.tower" "${ROOT}/examples/proofs/triangle.tower")
endif()
set(output "${CMAKE_CURRENT_BINARY_DIR}/${THEOREM}.lean")
execute_process(COMMAND "${CHECKER}" --mutations "${ROOT}" ${inputs}
  OUTPUT_FILE "${output}" RESULT_VARIABLE status)
if(NOT status STREQUAL "0")
  file(READ "${output}" detail)
  message(FATAL_ERROR "Proof export failed (${status})\n${detail}")
endif()
execute_process(COMMAND "${LEAN}" "${output}" RESULT_VARIABLE status
  OUTPUT_VARIABLE report ERROR_VARIABLE diagnostics OUTPUT_STRIP_TRAILING_WHITESPACE)
if(NOT status STREQUAL "0" OR NOT report STREQUAL "'${THEOREM}' does not depend on any axioms")
  message(FATAL_ERROR "Lean audit failed (${status})\n${report}\n${diagnostics}")
endif()
message(STATUS "${report}")
