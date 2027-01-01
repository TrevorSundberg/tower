# The test driver owns a compiler world and shares the ordinary parser,
# module resolution, syntax entity and evaluator implementations.
get_property(proof_triple GLOBAL PROPERTY TOWER_COMPILER_TRIPLE)
set(proof_root "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
set(proof_examples "${proof_root}/examples/proofs")
tower_runtime_object(tower-proof-check "${proof_root}/tests/proof_check.tower" "${proof_triple}")
# Compile proof text separately to stay within the bootstrap compiler's
# semantic memory budget. All objects use the same target.
tower_runtime_object(tower-proof-calls "${proof_root}/tests/proof_lean_calls.tower" "${proof_triple}")
tower_runtime_object(tower-proof-decisions "${proof_root}/tests/proof_lean_decision_chain.tower" "${proof_triple}")
tower_runtime_object(tower-proof-copies "${proof_root}/tests/proof_lean_copy_expansion.tower" "${proof_triple}")
tower_runtime_object(tower-proof-exports "${proof_root}/tests/proof_lean_exported_execution.tower" "${proof_triple}")
tower_runtime_object(tower-proof-capacity "${proof_root}/tests/proof_lean_capacity.tower" "${proof_triple}")
tower_runtime_object(tower-proof-held "${proof_root}/tests/proof_lean_saved_loan.tower" "${proof_triple}")
tower_runtime_object(tower-proof-returned "${proof_root}/tests/proof_lean_return_input.tower" "${proof_triple}")
# The first object includes library/bytes, so of tower-compiler-utilities only utf8 is linked.
add_executable(tower-proof-check "${tower-proof-check_OBJECT}" "${tower-proof-calls_OBJECT}" "${tower-proof-decisions_OBJECT}"
  "${tower-proof-copies_OBJECT}" "${tower-proof-exports_OBJECT}" "${tower-proof-capacity_OBJECT}" "${tower-proof-held_OBJECT}"
  "${tower-proof-returned_OBJECT}" "${CMAKE_CURRENT_BINARY_DIR}/tower-compiler-utf8.o")
set_target_properties(tower-proof-check PROPERTIES LINKER_LANGUAGE CXX)
target_link_libraries(tower-proof-check PRIVATE tower-compiler-parser-nodes tower-compiler-semantics
  tower-compiler-entities tower-compiler-memory tower-parser-fixtures)
add_test(NAME tower-proof-swap COMMAND tower-proof-check --mutations
  "${proof_root}" "${proof_examples}/swap.tower")
add_test(NAME tower-proof-triangle COMMAND tower-proof-check --mutations
  "${proof_root}" "${proof_examples}/hol.tower" "${proof_examples}/triangle.tower")
add_test(NAME tower-proof-slots COMMAND tower-proof-check --mutations
  "${proof_root}" --slots "${proof_root}/examples/stronghold_counter.tower" counter)
add_test(NAME tower-proof-control-slots COMMAND tower-proof-check --mutations
  "${proof_root}" --slots "${proof_root}/examples/stronghold_control.tower" control)
add_test(NAME tower-proof-temporal COMMAND tower-proof-check --mutations
  "${proof_root}" "${proof_examples}/temporal.tower")
add_test(NAME tower-proof-void-progress COMMAND tower-proof-check --mutations
  "${proof_root}" --progress "${proof_root}/examples/stronghold_void.tower")
add_test(NAME tower-proof-void-nested-progress COMMAND tower-proof-check --mutations
  "${proof_root}" --progress "${proof_root}/examples/stronghold_void_nested.tower")
add_test(NAME tower-proof-void-saved-nested-progress COMMAND tower-proof-check --mutations
  "${proof_root}" --progress "${proof_root}/examples/stronghold_void_saved_nested.tower")
add_test(NAME tower-proof-tally COMMAND tower-proof-check
  "${proof_root}" --all-roots "${proof_examples}/stronghold_access/tally.tower" tally
  "${proof_root}/examples/stronghold_borrow.tower")
add_test(NAME tower-proof-reuse COMMAND tower-proof-check
  "${proof_root}" --borrowed "${proof_examples}/stronghold_access/reuse.tower")
add_test(NAME tower-proof-reset COMMAND tower-proof-check
  "${proof_root}" --borrowed "${proof_root}/examples/stronghold_reset.tower")
add_test(NAME tower-proof-increment COMMAND tower-proof-check
  "${proof_root}" --borrowed "${proof_root}/examples/stronghold_increment.tower")
add_test(NAME tower-proof-copy COMMAND tower-proof-check
  "${proof_root}" --borrowed "${proof_root}/examples/stronghold_copy.tower")
add_test(NAME tower-proof-shared COMMAND tower-proof-check --mutations
  "${proof_root}" --borrowed "${proof_root}/examples/stronghold_shared.tower")
add_test(NAME tower-proof-round COMMAND tower-proof-check --mutations
  "${proof_root}" --borrowed "${proof_root}/examples/stronghold_round.tower" --branches
  "${proof_examples}/stronghold_access/choose_high.tower" "${proof_examples}/stronghold_access/choose_low.tower")
add_test(NAME tower-proof-score COMMAND tower-proof-check
  "${proof_root}" --borrowed "${proof_root}/examples/stronghold_score.tower")
add_test(NAME tower-proof-via-name COMMAND tower-proof-check
  "${proof_root}" --all-roots "${proof_examples}/stronghold_access/via_name.tower")
add_test(NAME tower-proof-aliases COMMAND tower-proof-check --mutations
  "${proof_root}" --replay-entry "${proof_root}/examples/stronghold_aliases.tower" aliases)
add_test(NAME tower-proof-void-saved-branch-nested-progress COMMAND tower-proof-check --mutations
  "${proof_root}" --progress "${proof_root}/examples/stronghold_void_saved_branch_nested.tower")
add_test(NAME tower-proof-guarded-transfer COMMAND tower-proof-check
  "${proof_root}" --infer-heap "${proof_examples}/offset_heap.tower"
  --guard "${proof_examples}/stronghold_access/can_transfer.tower"
  --owner "${proof_examples}/stronghold_access/owned.tower" score
  --array-entry "${proof_examples}/stronghold_access/forward.tower")
add_test(NAME tower-proof-array-entry COMMAND tower-proof-check
  "${proof_root}" --record-array-entry "${proof_examples}/stronghold_access/prices.tower")
add_test(NAME tower-proof-array-copy COMMAND tower-proof-check --mutations
  "${proof_root}" --record-array-entry "${proof_examples}/stronghold_access/lent.tower")
add_test(NAME tower-proof-array-relay COMMAND tower-proof-check --mutations
  "${proof_root}" --record-array-entry "${proof_examples}/stronghold_access/relay.tower")
add_test(NAME tower-proof-array-restock COMMAND tower-proof-check --mutations
  "${proof_root}" --record-array-entry "${proof_examples}/stronghold_access/restock.tower")
add_test(NAME tower-proof-array-inventory COMMAND tower-proof-check --mutations
  "${proof_root}" --record-array-entry "${proof_examples}/stronghold_access/inventory.tower")
add_test(NAME tower-proof-saved-element COMMAND tower-proof-check
  "${proof_root}" --record-saved-element "${proof_examples}/stronghold_access/saved_price.tower")
add_test(NAME tower-proof-last-use COMMAND tower-proof-check
  "${proof_root}" --record-last-use "${proof_examples}/stronghold_access/last_use.tower")
add_test(NAME tower-proof-bindings COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/fresh_price.tower")
add_test(NAME tower-proof-element-call COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/set_price.tower")
add_test(NAME tower-proof-copy-reference COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/copy_reference.tower")
add_test(NAME tower-proof-element-store COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/copy_price.tower")
add_test(NAME tower-proof-index-read COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/read_price.tower")
add_test(NAME tower-proof-previous-price COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/previous_price.tower")
add_test(NAME tower-proof-swap-prices COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/swap_prices.tower")
add_test(NAME tower-proof-update-prices COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/update_prices.tower")
add_test(NAME tower-proof-write-through COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/write_through.tower")
add_test(NAME tower-proof-restore-price COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/restore_price.tower")
add_test(NAME tower-proof-guarded-restore COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/guarded_restore.tower")
add_test(NAME tower-proof-return-price COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/return_price.tower")
add_test(NAME tower-proof-branch-price COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/branch_price.tower" --check-loans)
add_test(NAME tower-proof-choose-price COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/choose_price.tower" --check-loans)
add_test(NAME tower-proof-optional-offer COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/optional_offer.tower" --check-loans)
add_test(NAME tower-proof-offer-helper COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/offer_helper.tower" --check-loans)
add_test(NAME tower-proof-guarded-offer COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/guarded_offer.tower" --check-loans)
add_test(NAME tower-proof-guarded-sequence COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/guarded_sequence.tower" --check-loans)
add_test(NAME tower-proof-local-offer COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/local_offer.tower" --check-loans)
add_test(NAME tower-proof-local-price COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/local_price.tower" --check-loans)
add_test(NAME tower-proof-branch-call COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/branch_call.tower" --check-loans)
add_test(NAME tower-proof-price-changes COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/price_changes.tower")
add_test(NAME tower-proof-shared-price COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/shared_price.tower" --shared-example)
add_test(NAME tower-proof-checkout-price COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/checkout_price.tower" --checkout-example)
add_test(NAME tower-proof-last-reader COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/last_reader.tower")
# Exercise the two readers together in the native suite. The optional
# proof audit below shares the last-reader module across all projections.
set(copy_arrays set_price return_price branch_call price_changes offer_helper)
set(local_arrays read_price read_saved write_through shared_price checkout_price
  last_reader sale_label trial_price capped_price branch_price local_price
  update_prices swap_prices previous_price copy_reference restore_price
  choose_price optional_offer local_offer copy_price)
set(guard_arrays fresh_price guarded_changes guarded_offer guarded_restore
  guarded_sequence last_use owned saved_price)
foreach(group IN ITEMS copy_arrays local_arrays guard_arrays)
  list(TRANSFORM ${group} PREPEND "${proof_examples}/stronghold_access/")
  list(TRANSFORM ${group} APPEND ".tower")
endforeach()
add_test(NAME tower-proof-admitted-arrays COMMAND tower-proof-check
  "${proof_root}" --admit-arrays ${copy_arrays} "${proof_examples}/stronghold_access/read_price.tower"
  "${proof_examples}/stronghold_access/guarded_changes.tower")
set(borrowed_frames
  "${proof_examples}/stronghold_access/lent.tower" first_price
  "${proof_examples}/stronghold_access/relay.tower" last_price
  "${proof_examples}/stronghold_access/restock.tower" last_price
  "${proof_examples}/stronghold_access/destination_first.tower" first_price
  "${proof_root}/tests/proof_calls/same_first.tower" first_price
  "${proof_root}/tests/proof_calls/same_second.tower" first_price)
set(export_frames "${proof_examples}/stronghold_access/prices.tower" first_price
  "${proof_examples}/stronghold_access/forward.tower" forward ${borrowed_frames})
add_test(NAME tower-proof-export-frames COMMAND tower-proof-check
  "${proof_root}" --audit-entry ${export_frames})
set(library_helper "${proof_examples}/stronghold_access/delay.tower" cue_delay)
set(library_frames "${proof_examples}/stronghold_access/panel.tower" right_brightness ${library_helper})
add_test(NAME tower-proof-export-library COMMAND tower-proof-check
  "${proof_root}" --export-library ${library_frames})
# Exercise both kinds of owner through the public path without fixed answers.
set(active_frame "${proof_examples}/stronghold_access/active_inventory.tower" active_inventory)
add_test(NAME tower-proof-active-slots COMMAND tower-proof-check
  "${proof_root}" --active-slots ${active_frame})
add_test(NAME tower-proof-active-capacity COMMAND tower-proof-check
  "${proof_root}" --active-capacity "${proof_examples}/stronghold_access/five_shelves.tower" active_inventory)
add_test(NAME tower-proof-active-starts COMMAND tower-proof-check
  "${proof_root}" --active-starts "${proof_examples}/stronghold_access/five_shelves.tower" active_inventory)
add_test(NAME tower-proof-active-width-stock COMMAND tower-proof-check
  "${proof_root}" --active-starts "${proof_examples}/stronghold_access/width_stock.tower" active_inventory)
add_test(NAME tower-proof-active-delayed-entry COMMAND tower-proof-check
  "${proof_root}" --active-starts "${proof_examples}/stronghold_access/delayed.tower" active_inventory)
add_test(NAME tower-proof-active-entry COMMAND tower-proof-check
  "${proof_root}" --active-entry ${active_frame})
add_test(NAME tower-proof-active-saved-entry COMMAND tower-proof-check
  "${proof_root}" --active-entry "${proof_examples}/stronghold_access/dependent.tower" active_inventory)
add_test(NAME tower-proof-held-entry COMMAND tower-proof-check --mutations
  "${proof_root}" --held-entry "${proof_examples}/stronghold_access/held.tower" active_inventory shelf-counts)
set(inventory_frame "${proof_examples}/stronghold_access/inventory.tower" inventory)
set(sensor_frame "${proof_examples}/stronghold_access/sensors.tower" display_reading)
set(readback_frame "${proof_examples}/stronghold_access/readback.tower" readback)
set(assignment_frame "${proof_examples}/stronghold_access/assign_result.tower" forward)
add_test(NAME tower-proof-export-inventory COMMAND tower-proof-check
  "${proof_root}" --export-entry ${inventory_frame} ${sensor_frame} ${readback_frame} ${assignment_frame})
add_test(NAME tower-proof-assignment-target COMMAND tower-proof-check --mutations
  "${proof_root}" --export-entry ${assignment_frame})
add_test(NAME tower-proof-guarded-changes COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/guarded_changes.tower")
add_test(NAME tower-proof-sale-label COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/sale_label.tower")
add_test(NAME tower-proof-trial-price COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/trial_price.tower")
add_test(NAME tower-proof-capped-price COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/capped_price.tower")
add_test(NAME tower-proof-saved-read COMMAND tower-proof-check
  "${proof_root}" --record-bindings "${proof_examples}/stronghold_access/read_saved.tower")
add_test(NAME tower-proof-heap-update COMMAND tower-proof-check --mutations
  "${proof_root}" --infer-heap "${proof_examples}/update_heap.tower"
  --conflict "${proof_root}/tests/./proof_invalid/competing_update.tower")
add_test(NAME tower-proof-heap COMMAND tower-proof-check --mutations
  "${proof_root}" --heap-permissions "${proof_root}/examples/stronghold_heap.tower"
  "${proof_root}/tests/proof_invalid/discarded_element.tower"
  "${proof_root}/tests/proof_invalid/reused_address.tower"
  "${proof_root}/tests/proof_invalid/outside_element.tower"
  "${proof_root}/tests/proof_invalid/../proof_invalid/loan_conflict.tower")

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
if(NOT TOWER_LEAN_EXECUTABLE)
  # Exercise both target layouts in the Foundation interpreter and the proof
  # export in the normal recipe. Only the Lean configuration checks the theorem.
  add_test(NAME tower-proof-callback-export COMMAND tower-proof-check --mutations
    "${proof_root}" --replay-entry "${proof_root}/examples/stronghold_callback.tower" callback)
  add_test(NAME tower-proof-recursive-export COMMAND tower-proof-check --mutations
    "${proof_root}" --replay-entry "${proof_examples}/stronghold_recursive.tower" recursive-sum)
  add_test(NAME tower-proof-repeated-export COMMAND tower-proof-check
    "${proof_root}" --all-roots "${proof_examples}/stronghold_access/repeated.tower" repeated)
  add_test(NAME tower-proof-imported-export COMMAND tower-proof-check
    "${proof_root}" --all-roots "${proof_examples}/stronghold_access/imported.tower" team)
  add_test(NAME tower-proof-scoped-calls-export COMMAND tower-proof-check
    "${proof_root}" --all-roots "${proof_examples}/stronghold_access/scoped_calls.tower" call-chain total_after_two_calls)
  add_test(NAME tower-proof-mixed-calls-export COMMAND tower-proof-check
    "${proof_root}" --all-roots "${proof_examples}/stronghold_access/mixed.tower" call-chain total)
  add_test(NAME tower-proof-saved-calls-export COMMAND tower-proof-check
    "${proof_root}" --all-roots "${proof_examples}/stronghold_access/saved.tower" call-chain total)
  add_test(NAME tower-proof-branch-calls-export COMMAND tower-proof-check
    "${proof_root}" --all-roots "${proof_examples}/stronghold_access/branch.tower" call-chain total)
  add_test(NAME tower-proof-closed-export COMMAND tower-proof-check
    "${proof_root}" --closed-entry "${proof_root}/examples/stronghold_calls.tower")
  add_test(NAME tower-proof-loop-export COMMAND tower-proof-check --mutations
    "${proof_root}" --closed-entry "${proof_root}/examples/stronghold_counter.tower" counter)
  add_test(NAME tower-proof-public-export COMMAND tower-proof-check --mutations
    "${proof_root}" --all-roots "${proof_root}/examples/stronghold_box_office.tower" box-office)
  add_test(NAME tower-proof-rides-export COMMAND tower-proof-check --mutations
    "${proof_root}" --all-roots "${proof_root}/examples/stronghold_rides.tower" rides)
  add_test(NAME tower-proof-parcel-export COMMAND tower-proof-check --mutations
    "${proof_root}" --all-roots "${proof_root}/examples/stronghold_parcel.tower" parcel)
  add_test(NAME tower-proof-seats-export COMMAND tower-proof-check --mutations
    "${proof_root}" --all-roots "${proof_root}/examples/stronghold_seats.tower" seats)
  add_test(NAME tower-proof-tickets-export COMMAND tower-proof-check --mutations
    "${proof_root}" --all-roots "${proof_root}/examples/stronghold_tickets.tower" tickets)
  add_test(NAME tower-proof-admission-export COMMAND tower-proof-check --mutations
    "${proof_root}" --all-roots "${proof_root}/examples/stronghold_admission.tower" admission)
  add_test(NAME tower-proof-fees-export COMMAND tower-proof-check --mutations
    "${proof_root}" --all-roots "${proof_root}/examples/stronghold_fees.tower" fees)
endif()
option(TOWER_LEAN_KERNEL "Build the Lean export checker and the prove command on Linux x64" OFF)
set(TOWER_LEAN_ARENA "" CACHE FILEPATH "Pinned lean-arena-tests.tar.gz for offline replay")
set(TOWER_LEAN_MATHLIB "" CACHE FILEPATH "Pinned complete Mathlib.ndjson for offline replay")
# Exercise the same example through the public proof command when both
# checkers are available. The ordinary build still checks its projection.
if(NOT (TOWER_LEAN_KERNEL AND TOWER_LEAN_EXECUTABLE))
  add_test(NAME tower-proof-returned-export COMMAND tower-proof-check
    "${proof_root}" --returned-entry "${proof_root}/examples/stronghold_apples.tower")
  foreach(caller IN ITEMS sale loop break read)
    add_test(NAME tower-proof-returned-${caller}-export COMMAND tower-proof-check
      "${proof_root}" --returned-entry "${proof_examples}/stronghold_returned_${caller}.tower")
  endforeach()
  add_test(NAME tower-proof-returned-save-export COMMAND tower-proof-check
    "${proof_root}" --returned-entry "${proof_examples}/stronghold_returned_save.tower")
  add_test(NAME tower-proof-heap-reuse COMMAND tower-proof-check
    "${proof_root}" --infer-heap "${proof_examples}/reuse_heap.tower")
endif()
if((TOWER_LEAN_ARENA OR TOWER_LEAN_MATHLIB) AND NOT TOWER_LEAN_KERNEL)
  message(FATAL_ERROR "Set TOWER_LEAN_KERNEL=ON to run the requested Lean export tests")
endif()
if(TOWER_LEAN_KERNEL)
  if(NOT proof_triple MATCHES "^x86_64-.*linux.*gnu")
    message(FATAL_ERROR "The prove command starts Lean only on Linux x64")
  endif()
  tower_guest_runtime(host-library "${proof_triple}" posix OFF UNINSTRUMENTED)
  get_property(proof_runtime GLOBAL PROPERTY TOWER_GUEST_host-library_OBJECT)
  function(tower_lean_program name source)
    tower_runtime_object(${name} "${proof_root}/${source}.tower" "${proof_triple}")
    add_executable(${name} "${${name}_OBJECT}" "${proof_runtime}")
    set_target_properties(${name} PROPERTIES LINKER_LANGUAGE C)
  endfunction()
  # These also run on other systems, so the compiler links them by itself.
  function(tower_lean_tool name source)
    set(program "${CMAKE_CURRENT_BINARY_DIR}/${name}")
    add_custom_command(OUTPUT "${program}"
      COMMAND "${TOWER_BOOTSTRAP_COMPILER}" "${proof_root}/${source}.tower" --jobs "${TOWER_COMPILER_JOBS}"
        --foundation "${proof_root}/foundation.tower" --providers "${proof_root}/host/tool_targets.tower"
        --cc "${TOWER_RUNTIME_HOST_CC}" -o "${program}" --depfile "${program}.d"
      DEPFILE "${program}.d" DEPENDS "${proof_root}/${source}.tower" "${TOWER_BOOTSTRAP_COMPILER}" VERBATIM)
    # Ninja builds a file by its name, so a target of the same name would be a second rule for it.
    add_custom_target(${name}-program ALL DEPENDS "${program}")
    set(${name}_PROGRAM "${program}" PARENT_SCOPE)
  endfunction()
  tower_lean_tool(tower-check-lean tools/check_lean)
  tower_lean_program(tower-prove tools/prove)
  tower_lean_program(tower-returned-read tests/returned_paths/checked_read)
  tower_lean_program(tower-returned-save tests/returned_paths/checked_save)
  add_dependencies(tower-prove tower-proof-check tower-check-lean-program tower-returned-read tower-returned-save)
  tower_lean_program(tower-proof-lean-entry-checks tests/proof_entry_main)
  add_test(NAME tower-proof-lean-entry-checks COMMAND tower-proof-lean-entry-checks)
  tower_lean_program(tower-lean-successor examples/proofs/successor)
  tower_lean_tool(tower-lean-reader tests/lean_reader)
  add_test(NAME tower-proof-lean-reader COMMAND "${tower-lean-reader_PROGRAM}" "${proof_root}/tests/lean_identity.ndjson")
  foreach(suite IN ITEMS ARENA MATHLIB)
    if(TOWER_LEAN_${suite})
      string(TOLOWER "${suite}" label)
      add_test(NAME tower-proof-lean-${label}
        COMMAND "${CMAKE_COMMAND}" "-D${suite}=${TOWER_LEAN_${suite}}"
          "-DCHECKER=${tower-check-lean_PROGRAM}"
          -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanReplay.cmake")
      set_tests_properties(tower-proof-lean-${label} PROPERTIES RUN_SERIAL TRUE TIMEOUT 4300)
    endif()
  endforeach()
  if(TOWER_LEAN_EXECUTABLE)
    get_filename_component(lean_bin "${TOWER_LEAN_EXECUTABLE}" DIRECTORY)
    add_dependencies(tower-proof-lean-entry-checks tower-prove)
    # The five-shelves batch checks both the library and the startup
    # claim. It also checks target-specific stock and delayed prints.
    foreach(case IN ITEMS five-shelves held-entry held-literal returned-entry returned-read returned-save heap-reuse heap-conflict missing-symbol unsupported-caller library-caller missing-library unsupported-prefix missing-startup
        stale-copy redirected-copy reversed-print extra-print missing-print)
      add_test(NAME tower-proof-lean-entry-${case}
        COMMAND tower-proof-lean-entry-checks "--${case}" "${proof_root}"
          "$<TARGET_FILE_DIR:tower-prove>" "${lean_bin}")
    endforeach()
    add_test(NAME tower-proof-lean-entry-wrong-print
      COMMAND tower-proof-lean-entry-checks --wrong-print "${proof_root}"
        "$<TARGET_FILE_DIR:tower-prove>" "${lean_bin}" "${TOWER_BOOTSTRAP_COMPILER}")
    tower_lean_program(tower-lean-mutation tests/lean_successor)
    add_test(NAME tower-proof-lean-successor
      COMMAND "${CMAKE_COMMAND}" "-DLEAN=${TOWER_LEAN_EXECUTABLE}"
        "-DEXAMPLE=$<TARGET_FILE:tower-lean-successor>"
        "-DMUTATE=$<TARGET_FILE:tower-lean-mutation>"
        "-DCHECKER=${tower-check-lean_PROGRAM}"
        "-DEXPORTER=${lean_bin}/leanexport" "-DORACLE=${lean_bin}/leanchecker"
        -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanSuccessor.cmake")
  endif()
endif()
if(TOWER_LEAN_EXECUTABLE)
  set(lean_replay_args)
  set(lean_entry_args)
  if(TOWER_LEAN_KERNEL)
    set(lean_replay_args "-DREPLAY=${tower-check-lean_PROGRAM}" "-DEXPORTER=${lean_bin}/leanexport")
    set(lean_entry_args "-DENTRY_CHECKS=$<TARGET_FILE:tower-proof-lean-entry-checks>")
  endif()
  foreach(entry IN ITEMS stronghold_units/numbers stronghold_exports stronghold_callback stronghold_calls stronghold_routes stronghold_receipt stronghold_box_office stronghold_rides stronghold_parcel stronghold_seats stronghold_tickets stronghold_fees stronghold_admission stronghold_arithmetic stronghold_unsigned stronghold_conversion stronghold_range_error stronghold_partial_output stronghold_void stronghold_void_nested stronghold_void_saved_nested stronghold_void_saved_branch_nested proofs/stronghold_generated/generated proofs/stronghold_recursive stronghold_counter stronghold_local_address stronghold_control
      stronghold_aliases stronghold_score stronghold_reset stronghold_increment stronghold_copy stronghold_shared stronghold_round
      proofs/stronghold_access/tally proofs/stronghold_access/via_name proofs/stronghold_access/reuse
      proofs/stronghold_access/repeated proofs/stronghold_access/imported proofs/stronghold_access/scoped_calls
      proofs/stronghold_access/mixed proofs/stronghold_access/saved proofs/stronghold_access/branch)
    get_filename_component(export_name "${entry}" NAME)
    add_test(NAME tower-proof-lean-export-${export_name}
      COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
        "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}" "-DTHEOREM=program_slots"
        "-DEXPORT_SOURCE=${proof_root}/examples/${entry}.tower" "-DEXPORT_NAME=${export_name}"
        ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  endforeach()
  add_test(NAME tower-proof-lean-heap
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}" "-DHEAP_SOURCE=${proof_root}/examples/stronghold_heap.tower"
      "-DHEAP_DENIED=${proof_root}/tests/proof_invalid/discarded_element.tower"
      "-DHEAP_REUSED=${proof_root}/tests/proof_invalid/reused_address.tower"
      "-DHEAP_OUTSIDE=${proof_root}/tests/proof_invalid/outside_element.tower"
      "-DHEAP_CONFLICT=${proof_root}/tests/proof_invalid/loan_conflict.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-inferred-heap
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DINFER_SOURCE=${proof_examples}/shared_heap.tower" ${lean_entry_args}
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-heap-update
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DINFER_SOURCE=${proof_examples}/update_heap.tower" "-DINFER_SUFFIX=_update"
      "-DINFER_CONFLICT=${proof_root}/tests/proof_invalid/competing_update.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-offset-heap
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DINFER_SOURCE=${proof_examples}/offset_heap.tower" "-DINFER_SUFFIX=_offset" ${lean_entry_args}
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-guarded-transfer
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DINFER_SOURCE=${proof_examples}/offset_heap.tower" "-DINFER_SUFFIX=_transfer"
      "-DTRANSFER_SOURCE=${proof_examples}/stronghold_access/can_transfer.tower"
      "-DOWNER_SOURCE=${proof_examples}/stronghold_access/owned.tower"
      "-DARRAY_FUNCTION=${proof_examples}/stronghold_access/forward.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-array-entry
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DRECORD_ENTRY=${proof_examples}/stronghold_access/prices.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-array-copy
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DPRIVATE_COPY=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/lent.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-array-relay
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DPRIVATE_COPY=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/relay.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-array-restock
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DPRIVATE_COPY=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/restock.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-saved-element
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DSAVED_ELEMENT=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/saved_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-last-use
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DLAST_USE=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/last_use.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-bindings
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/fresh_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-element-call
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DELEMENT_CALL=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/set_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-copy-reference
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DCOPY_REFERENCE=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/copy_reference.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-element-store
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DELEMENT_STORE=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/copy_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-index-read
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DINDEX_READ=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/read_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-previous-price
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DPREVIOUS_PRICE=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/previous_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-swap-prices
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DSWAP_PRICES=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/swap_prices.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-update-prices
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DUPDATE_PRICES=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/update_prices.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-write-through
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DWRITE_THROUGH=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/write_through.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-restore-price
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DRESTORE_PRICE=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/restore_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-guarded-restore
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DGUARDED_RESTORE=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/guarded_restore.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-return-price
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DRETURN_PRICE=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/return_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-branch-price
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DFORK_LOANS=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/branch_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-choose-price
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DFORK_LOANS=ON" "-DCHOOSE_PRICE=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/choose_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-optional-offer
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DFORK_LOANS=ON" "-DOPTIONAL_OFFER=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/optional_offer.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-offer-helper
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DFORK_LOANS=ON" "-DOFFER_HELPER=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/offer_helper.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-guarded-offer
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DFORK_LOANS=ON" "-DGUARDED_OFFER=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/guarded_offer.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-guarded-sequence
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DFORK_LOANS=ON" "-DGUARDED_SEQUENCE=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/guarded_sequence.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-local-offer
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DFORK_LOANS=ON" "-DLOCAL_OFFER=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/local_offer.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-local-price
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DFORK_LOANS=ON" "-DLOCAL_PRICE=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/local_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-branch-call
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DFORK_LOANS=ON" "-DBRANCH_CALL=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/branch_call.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-price-changes
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DPRICE_CHANGES=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/price_changes.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-shared-price
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DSHARED_PRICE=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/shared_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-checkout-price
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DCHECKOUT_PRICE=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/checkout_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-last-reader
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DLAST_READER=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/last_reader.tower"
      "-DCOPY_ARRAYS=${copy_arrays}" "-DLOCAL_ARRAYS=${local_arrays}" "-DGUARD_ARRAYS=${guard_arrays}"
      "-DEXPORT_FRAMES=${export_frames}" "-DBORROWED_FRAMES=${borrowed_frames}" "-DINVENTORY_FRAME=${inventory_frame}"
      "-DACTIVE_FRAME=${active_frame}"
      "-DACTIVE_SAVED_FRAME=${proof_examples}/stronghold_access/dependent.tower;active_inventory"
      "-DSENSOR_FRAME=${sensor_frame}" "-DREADBACK_FRAME=${readback_frame}" "-DASSIGNMENT_FRAME=${assignment_frame}"
      "-DLIBRARY_FRAMES=${library_frames}" "-DLIBRARY_HELPER=${library_helper}"
      ${lean_entry_args} ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-guarded-changes
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DGUARDED_CHANGES=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/guarded_changes.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-sale-label
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DSALE_LABEL=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/sale_label.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-trial-price
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DTRIAL_PRICE=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/trial_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-capped-price
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DBRANCH_PRICE=ON" "-DCAPPED_PRICE=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/capped_price.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-saved-read
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}"
      "-DBINDINGS=ON" "-DSAVED_READ=ON" "-DRECORD_ENTRY=${proof_examples}/stronghold_access/read_saved.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  add_test(NAME tower-proof-lean-control_slots
    COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
      "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}" "-DTHEOREM=program_slots"
      "-DSLOT_SOURCE=${proof_root}/examples/stronghold_control.tower"
      ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  foreach(theorem IN ITEMS swap triangle_formula four_parts row_safe program_slots)
    add_test(NAME tower-proof-lean-${theorem}
      COMMAND "${CMAKE_COMMAND}" "-DCHECKER=$<TARGET_FILE:tower-proof-check>"
        "-DLEAN=${TOWER_LEAN_EXECUTABLE}" "-DROOT=${proof_root}" "-DTHEOREM=${theorem}"
        ${lean_replay_args} -P "${CMAKE_CURRENT_LIST_DIR}/TowerLeanAudit.cmake")
  endforeach()
endif()
