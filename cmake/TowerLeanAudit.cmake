# Only process and file transport lives here. The Tower exporter emits
# the theorem, the rejected alternative and the Lean axiom query.
set(inputs "${ROOT}/examples/proofs/swap.tower")
set(expected "'${THEOREM}' does not depend on any axioms")
if(THEOREM STREQUAL "triangle_formula")
  set(inputs "${ROOT}/examples/proofs/hol.tower" "${ROOT}/examples/proofs/triangle.tower")
elseif(THEOREM STREQUAL "program_slots")
  set(inputs --slots "${ROOT}/examples/stronghold_counter.tower" counter)
elseif(THEOREM STREQUAL "row_safe")
  set(inputs --row-policy)
elseif(THEOREM STREQUAL "four_parts")
  set(inputs "${ROOT}/examples/proofs/temporal.tower")
  # UInt64 operations and the standard library data structures used by
  # the executable semantics bring in these three Lean dependencies.
  set(axioms "depends on axioms: [propext, Classical.choice, Quot.sound]")
  set(expected "'four_parts' ${axioms}\n'next_revision' ${axioms}\n'atomic_publication' ${axioms}")
endif()
set(module "${THEOREM}")
if(EXPORT_SOURCE)
  set(module "export_${EXPORT_NAME}")
  set(inputs --progress "${EXPORT_SOURCE}")
elseif(SLOT_SOURCE)
  set(module "control_slots")
  set(inputs --slots "${SLOT_SOURCE}" control)
endif()
set(output "${CMAKE_CURRENT_BINARY_DIR}/${module}.lean")
execute_process(COMMAND "${CHECKER}" --mutations "${ROOT}" ${inputs}
  OUTPUT_FILE "${output}" RESULT_VARIABLE status)
if(NOT status STREQUAL "0")
  file(READ "${output}" detail)
  message(FATAL_ERROR "Proof export failed (${status})\n${detail}")
endif()
set(compile_args)
if(REPLAY)
  set(compile_args -o "${module}.olean")
endif()
execute_process(COMMAND "${LEAN}" ${compile_args} "${output}" RESULT_VARIABLE status
  OUTPUT_VARIABLE report ERROR_VARIABLE diagnostics OUTPUT_STRIP_TRAILING_WHITESPACE)
if(NOT status STREQUAL "0" OR NOT report STREQUAL expected)
  message(FATAL_ERROR "Lean audit failed (${status})\n${report}\n${diagnostics}")
endif()
message(STATUS "${report}")
if(REPLAY)
  set(names "${THEOREM}")
  if(THEOREM STREQUAL "four_parts")
    list(APPEND names next_revision atomic_publication)
  endif()
  execute_process(COMMAND "${CMAKE_COMMAND}" -E env "LEAN_PATH=${CMAKE_CURRENT_BINARY_DIR}"
    "${EXPORTER}" "${module}" -- ${names}
    OUTPUT_FILE "${module}.ndjson" COMMAND_ERROR_IS_FATAL ANY)
  foreach(jobs IN ITEMS 1 4)
    execute_process(COMMAND "${CMAKE_COMMAND}" -E env "IN=${module}.ndjson"
      "TOWER_LEAN_JOBS=${jobs}" "${REPLAY}"
      OUTPUT_FILE "${module}.${jobs}.tower.out" COMMAND_ERROR_IS_FATAL ANY)
  endforeach()
  execute_process(COMMAND "${CMAKE_COMMAND}" -E compare_files
    "${module}.1.tower.out" "${module}.4.tower.out" COMMAND_ERROR_IS_FATAL ANY)
endif()
