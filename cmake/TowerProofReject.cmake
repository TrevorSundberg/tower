list(TRANSFORM INPUTS REPLACE "^INVALID$" "${BAD}")
execute_process(COMMAND "${CHECKER}" "${ROOT}" ${INPUTS}
  RESULT_VARIABLE status OUTPUT_VARIABLE report OUTPUT_STRIP_TRAILING_WHITESPACE)
if(NOT status STREQUAL "1" OR NOT report STREQUAL "${BAD}:${EXPECT}\n-- derivation rejected")
  message(FATAL_ERROR "Expected ${BAD}:${EXPECT}, got exit ${status}\n${report}")
endif()
