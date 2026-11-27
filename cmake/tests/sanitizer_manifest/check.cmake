# Run after configuring the fixture. Give the interpreter the producer's exact bytes.
cmake_minimum_required(VERSION 3.20)
if(NOT FIXTURE_BINARY_DIR)
  message(FATAL_ERROR "Pass -DFIXTURE_BINARY_DIR=<configured fixture directory>")
endif()
get_filename_component(root "${FIXTURE_BINARY_DIR}" ABSOLUTE)
set(check "${root}/manifest-check")
configure_file("${root}/sanitizer-objects.tsv" "${check}/manifest.expected" COPYONLY)
configure_file("${CMAKE_CURRENT_LIST_DIR}/manifest_test.tower" "${check}/manifest_test.tower" COPYONLY)
string(REPLACE "\\" "\\\\" build_path "${root}")
string(REPLACE "\\" "\\\\" source_path "${CMAKE_CURRENT_LIST_DIR}")
file(CONFIGURE OUTPUT "${check}/manifest.tower" CONTENT [[import tower;
var BuildRoot: u8* = "@build_path@";
var SourceRoot: u8* = "@source_path@";
]] @ONLY ESCAPE_QUOTES)
execute_process(COMMAND "${CMAKE_CURRENT_LIST_DIR}/../../../bootstrap/linux-x64/towerc"
  --test "${check}/manifest_test.tower" --jobs 1 ERROR_VARIABLE summary ECHO_ERROR_VARIABLE COMMAND_ERROR_IS_FATAL ANY)
if(NOT summary STREQUAL "1 test passed for ${check}/manifest_test.tower\n")
  message(FATAL_ERROR "Expected one selected sanitizer inventory test")
endif()
