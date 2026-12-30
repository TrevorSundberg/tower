cmake_minimum_required(VERSION 3.20)

# Ninja owns outer build parallelism. Bootstrap children must not each admit
# the full host capacity; ordinary towerc invocations keep their existing policy.
set(TOWER_COMPILER_JOBS "1" CACHE STRING "Worker budget for each bootstrap compiler invocation")
if(NOT TOWER_COMPILER_JOBS MATCHES "^[1-9][0-9]*$")
  message(FATAL_ERROR "TOWER_COMPILER_JOBS must be a positive decimal worker count; outer parallelism is controlled by TOWER_BUILD_JOBS")
endif()
set(TOWER_SEMANTICS_JOBS "" CACHE STRING "Native semantics object worker budget (empty inherits TOWER_COMPILER_JOBS)")
if(NOT TOWER_SEMANTICS_JOBS STREQUAL "" AND
    (NOT TOWER_SEMANTICS_JOBS MATCHES "^[1-9][0-9]*$" OR TOWER_SEMANTICS_JOBS GREATER 256))
  message(FATAL_ERROR "Set TOWER_SEMANTICS_JOBS to a decimal worker count from 1 to 256, or leave it empty to inherit TOWER_COMPILER_JOBS")
endif()
set(TOWER_SANITIZER "" CACHE STRING "Optional native Tower object instrumentation: address or thread")
if(NOT TOWER_SANITIZER STREQUAL "" AND NOT TOWER_SANITIZER MATCHES "^(address|thread)$")
  message(FATAL_ERROR "TOWER_SANITIZER must be empty, address or thread")
endif()

project(scaffolding LANGUAGES C CXX VERSION 1)

if(TOWER_SANITIZER)
  if(NOT TOWER_NATIVE OR NOT CMAKE_SYSTEM_NAME STREQUAL "Linux"
      OR NOT CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux"
      OR NOT CMAKE_SYSTEM_PROCESSOR MATCHES "^(x86_64|AMD64)$"
      OR NOT CMAKE_C_COMPILER_ID STREQUAL "Clang"
      OR NOT CMAKE_CXX_COMPILER_ID STREQUAL "Clang"
      OR CMAKE_C_COMPILER_VERSION VERSION_LESS 19 OR NOT CMAKE_C_COMPILER_VERSION VERSION_LESS 20
      OR CMAKE_CXX_COMPILER_VERSION VERSION_LESS 19 OR NOT CMAKE_CXX_COMPILER_VERSION VERSION_LESS 20)
    message(FATAL_ERROR "TOWER_SANITIZER requires the native Linux x64 profile and Clang/LLVM 19")
  endif()
  # Object IR is instrumented explicitly; only the final link gets this flag.
  add_link_options("-fsanitize=${TOWER_SANITIZER}")
endif()

# Minimal bootstrap bridge: Tower owns the tool recipes and process execution.
# Requires only the published compiler and installed host LLVM.
option(TOWER_TOOLS_ONLY "Bootstrap the Linux x64 Tower build tools" OFF)
if(TOWER_TOOLS_ONLY)
  set(TOWER_TOOL "" CACHE STRING "Optional Tower build tool")
  if(NOT TOWER_BOOTSTRAP_COMPILER OR NOT CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux"
      OR NOT CMAKE_HOST_SYSTEM_PROCESSOR MATCHES "^(x86_64|AMD64)$")
    message(FATAL_ERROR "Tower tools require the verified Linux x64 bootstrap; see bootstrap/README.md")
  endif()
  include(cmake/TowerRuntime.cmake)
  set(tool_triple x86_64-unknown-linux-gnu)
  tower_guest_runtime(host-library "${tool_triple}" posix OFF UNINSTRUMENTED)
  get_property(tool_runtime GLOBAL PROPERTY TOWER_GUEST_host-library_OBJECT)
  # The release script links these two objects in its private staging directory.
  # Keep the driver's ordinary bootstrap language resources and import search.
  set(macho_driver "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/macho_link_driver.tower")
  set(macho_object "${CMAKE_CURRENT_BINARY_DIR}/macho_link_driver.o")
  get_property(tool_llvm GLOBAL PROPERTY TOWER_RUNTIME_LLVM_LIBRARY)
  add_custom_command(OUTPUT "${macho_object}"
    COMMAND "${TOWER_BOOTSTRAP_COMPILER}" "${macho_driver}" --jobs "${TOWER_COMPILER_JOBS}"
      --library --target "${tool_triple}" -o "${macho_object}" --depfile "${macho_object}.d"
    DEPFILE "${macho_object}.d"
    DEPENDS "${macho_driver}" "${TOWER_BOOTSTRAP_COMPILER}" "${tool_llvm}" VERBATIM)
  add_custom_target(tower-macho-link-inputs DEPENDS "${macho_object}" "${tool_runtime}")
  if(TOWER_TOOL STREQUAL "instrument_llvm")
    tower_instrumentation_tool()
    add_custom_target(tower-tools DEPENDS tower-instrument-llvm)
    return()
  endif()
  set(tool_object "${CMAKE_CURRENT_BINARY_DIR}/build_tools.o")
  set(tool_builder "${CMAKE_CURRENT_BINARY_DIR}/build_tools")
  add_custom_command(OUTPUT "${tool_object}" "${tool_builder}"
    COMMAND "${TOWER_BOOTSTRAP_COMPILER}" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tools/build_tools.tower"
      --jobs "${TOWER_COMPILER_JOBS}" --library --target "${tool_triple}"
      --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
      --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower"
      -o "${tool_object}" --depfile "${tool_object}.d"
    COMMAND "${TOWER_BOOTSTRAP_COMPILER}" --jobs "${TOWER_COMPILER_JOBS}" --link-executable "${tool_object}" "${tool_runtime}" -o "${tool_builder}"
    DEPFILE "${tool_object}.d"
    DEPENDS scaffolding/tools/build_tools.tower "${TOWER_BOOTSTRAP_COMPILER}" "${tool_runtime}" VERBATIM)
  add_custom_target(tower-tools
    COMMAND "${tool_builder}" "${TOWER_BOOTSTRAP_COMPILER}"
      "${CMAKE_CURRENT_SOURCE_DIR}" "${CMAKE_CURRENT_BINARY_DIR}/bin" "${tool_runtime}" "${TOWER_COMPILER_JOBS}" ${TOWER_TOOL}
    DEPENDS "${tool_builder}" VERBATIM)
  return()
endif()

include(cmake/TowerCompilerUtilities.cmake)
include(cmake/TowerInterpreter.cmake)

if(CMAKE_SYSTEM_NAME STREQUAL "Linux" AND NOT TOWER_SANITIZER)
  # Owned native compiler, parser and test targets use the published Tower
  # linker. Object emission and third-party compiler tools keep their toolchain.
  set(CMAKE_LINK_DEPENDS_USE_LINKER FALSE)
  set(CMAKE_C_LINK_EXECUTABLE "\"${TOWER_BOOTSTRAP_COMPILER}\" --jobs ${TOWER_COMPILER_JOBS} --link-executable <LINK_FLAGS> <OBJECTS> -o <TARGET> <LINK_LIBRARIES>")
  set(CMAKE_CXX_LINK_EXECUTABLE "${CMAKE_C_LINK_EXECUTABLE}")
endif()

option(TOWER_NATIVE "Build Tower's native compiler/linker driver against an installed LLVM" OFF)
if(TOWER_NATIVE)
  find_package(LLVM REQUIRED CONFIG)
  if(TOWER_SANITIZER AND NOT LLVM_PACKAGE_VERSION MATCHES "^19\\.")
    message(FATAL_ERROR "Tower sanitizer mode requires LLVM 19; configured package is ${LLVM_PACKAGE_VERSION}")
  endif()
  # Relocatable resources include the generated Tower runtime target artifacts.
  file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/share/tower")
  # The host entry selects the resources for both configure_file and the SCC kit.
  set(builtin_tools "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tools")
  set(builtin_entry "${builtin_tools}/list_builtin_modules.tower")
  set(builtin_host "${CMAKE_CURRENT_BINARY_DIR}/list_builtin_modules")
  set(builtin_inventory "${CMAKE_CURRENT_BINARY_DIR}/builtin_modules.txt")
  execute_process(COMMAND "${TOWER_BOOTSTRAP_COMPILER}" "${builtin_entry}" --jobs "${TOWER_COMPILER_JOBS}"
    -o "${builtin_host}" --depfile "${builtin_host}.d" COMMAND_ERROR_IS_FATAL ANY)
  execute_process(COMMAND "${CMAKE_COMMAND}" -E env "TOWER_BUILTIN_DEPFILE=${builtin_host}.d" "${builtin_host}"
    OUTPUT_FILE "${builtin_host}.inputs" COMMAND_ERROR_IS_FATAL ANY)
  file(STRINGS "${builtin_host}.inputs" builtin_inputs)
  set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${TOWER_BOOTSTRAP_COMPILER}" ${builtin_inputs})
  execute_process(COMMAND "${CMAKE_COMMAND}" -E env --unset=TOWER_BUILTIN_DEPFILE "${builtin_host}"
    OUTPUT_FILE "${builtin_inventory}" COMMAND_ERROR_IS_FATAL ANY)
  file(STRINGS "${builtin_inventory}" builtin_modules)
  foreach(resource IN LISTS builtin_modules)
    configure_file("scaffolding/${resource}" "share/tower/${resource}" COPYONLY)
  endforeach()
  # Run-time files of library modules, such as the JavaScript bridge.
  execute_process(COMMAND "${CMAKE_COMMAND}" -E env --unset=TOWER_BUILTIN_DEPFILE TOWER_BUILTIN_ASSETS=1 "${builtin_host}"
    OUTPUT_FILE "${builtin_inventory}.assets" COMMAND_ERROR_IS_FATAL ANY)
  file(STRINGS "${builtin_inventory}.assets" builtin_assets)
  foreach(resource IN LISTS builtin_assets)
    configure_file("scaffolding/${resource}" "share/tower/${resource}" COPYONLY)
  endforeach()
  # Native and sanitizer build directories survive a fresh checkout. Retire
  # only the script runtime outputs replaced by dynamic imports.
  if("library/dynamic.tower" IN_LIST builtin_modules)
    foreach(resource IN ITEMS library/script_application.tower library/script_import.tower
        library/script_native_watch.tower library/script_watch.tower
        script-linux-x64.a script-native-linux-x64.a)
      if(NOT resource IN_LIST builtin_modules AND NOT resource IN_LIST builtin_assets)
        file(REMOVE "${CMAKE_CURRENT_BINARY_DIR}/share/tower/${resource}")
      endif()
    endforeach()
  endif()
  # A reused build must not silently ship a retired or test-only module.
  file(GLOB installed_modules RELATIVE "${CMAKE_CURRENT_BINARY_DIR}/share/tower"
    "${CMAKE_CURRENT_BINARY_DIR}/share/tower/library/*.tower")
  foreach(resource IN LISTS installed_modules)
    if(NOT resource IN_LIST builtin_modules)
      message(FATAL_ERROR "Unowned resource in the native build: share/tower/${resource}. Remove the stale copy or configure a fresh build directory.")
    endif()
  endforeach()
  tower_compiler_utilities()
  tower_compiler_parser_nodes()
  tower_compiler_interpreter()
  add_executable(towerc)
  set_target_properties(towerc PROPERTIES LINKER_LANGUAGE CXX)
  target_link_libraries(towerc PRIVATE tower-compiler-parser-nodes tower-compiler-semantics tower-compiler-entities tower-compiler-utilities tower-compiler-memory)
  target_link_libraries(towerc PRIVATE LLVM tower-compiler-interpreter)
  include(cmake/TowerDriver.cmake)
  include(cmake/TowerStorageTests.cmake)
  include(cmake/TowerFormatTests.cmake)
  include(cmake/TowerWorkTests.cmake)
  include(cmake/TowerShaderEntryTests.cmake)
  include(cmake/TowerModuleShaderTests.cmake)
  foreach(host IN ITEMS towerc)
    target_compile_options(${host} PRIVATE -fno-exceptions)
  endforeach()
  return()
endif()

option(TOWER_BROWSER "Build the static playground's WASI reactor" OFF)
option(TOWER_BROWSER_LLVM "Also build the LLVM compiler experiment as a separate reactor" OFF)
option(TOWER_BROWSER_CROSS "Include CPU backends and native linkers in a separate browser compiler" OFF)
option(TOWER_BROWSER_THREADS "Use the WASI threads transport for compiler work" OFF)
if(TOWER_BROWSER)
  tower_compiler_utilities()
  tower_compiler_parser_nodes()
  tower_compiler_interpreter()
  add_executable(tower-browser)
  set_target_properties(tower-browser PROPERTIES LINKER_LANGUAGE CXX)
  target_link_libraries(tower-browser PRIVATE tower-compiler-interpreter tower-compiler-parser-nodes tower-compiler-semantics tower-compiler-entities tower-compiler-utilities tower-compiler-memory)
  target_compile_options(tower-browser PRIVATE -fno-exceptions -UNDEBUG)
  target_link_options(tower-browser PRIVATE --tower-reactor=browser
    $<$<CONFIG:Release>:-Wl,--strip-all>
    $<$<CONFIG:MinSizeRel>:-Wl,--strip-all>)
  if(TOWER_BROWSER_THREADS)
    target_link_options(tower-browser PRIVATE
      "-Wl,--allow-undefined-file=${CMAKE_CURRENT_SOURCE_DIR}/cmake/WorkImports.txt")
    set_property(TARGET tower-browser APPEND PROPERTY LINK_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/cmake/WorkImports.txt")
  endif()
  set_target_properties(tower-browser PROPERTIES OUTPUT_NAME tower SUFFIX .wasm)
  include(cmake/TowerIde.cmake)
  tower_ide_integrate(tower-browser)
  if(NOT TOWER_BROWSER_THREADS AND NOT TOWER_BROWSER_LLVM)
    # The script service owns a separately instantiated compiler and guest history.
    # Ordinary graph/LLVM runners and user-built compiler generations keep their ABI.
    add_executable(tower-script-runtime)
    set_target_properties(tower-script-runtime PROPERTIES LINKER_LANGUAGE CXX OUTPUT_NAME script_runtime SUFFIX .wasm)
    get_target_property(browser_libraries tower-browser LINK_LIBRARIES)
    get_target_property(browser_options tower-browser LINK_OPTIONS)
    target_link_libraries(tower-script-runtime PRIVATE ${browser_libraries})
    target_link_options(tower-script-runtime PRIVATE ${browser_options})
    tower_ide_integrate(tower-script-runtime SCRIPT)
    function(tower_browser_module target source output)
      set(entry "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/${source}")
      set(product "${CMAKE_CURRENT_BINARY_DIR}/${output}.wasm")
      add_custom_command(OUTPUT "${product}"
        COMMAND "${TOWER_BOOTSTRAP_COMPILER}" "${entry}" --jobs 1 --target wasm32-unknown-unknown
          --cc "${CMAKE_C_COMPILER}" --emit exe -o "${product}" --depfile "${product}.d"
        DEPFILE "${product}.d" DEPENDS "${entry}" "${TOWER_BOOTSTRAP_COMPILER}" VERBATIM)
      add_custom_target("${target}" ALL DEPENDS "${product}")
    endfunction()
    tower_browser_module(tower-stream-history host/stream_history.tower stream_history)
    tower_browser_module(tower-script-recorder host/ide_script_recorder.tower script_recorder)
    # The emitted guest and its recorder share one linear memory and indirect
    # function table. Package a relocatable input for the browser linker.
    get_filename_component(bootstrap_dir "${TOWER_BOOTSTRAP_COMPILER}" DIRECTORY)
    get_filename_component(sdk_bin "${CMAKE_C_COMPILER}" DIRECTORY)
    set(guest_runtime "${bootstrap_dir}/share/tower/runtime-wasm32.ll")
    execute_process(COMMAND "${CMAKE_C_COMPILER}" --print-file-name=libc.a
      OUTPUT_VARIABLE guest_libc OUTPUT_STRIP_TRAILING_WHITESPACE COMMAND_ERROR_IS_FATAL ANY)
    set(host_entry "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/host/native_opcode_entry.tower")
    add_custom_command(OUTPUT native_opcode_entry.o
      COMMAND "${TOWER_BOOTSTRAP_COMPILER}" "${host_entry}" --library --emit object --jobs 1
        --target wasm32-unknown-unknown -o native_opcode_entry.o --depfile native_opcode_entry.d
      DEPFILE native_opcode_entry.d DEPENDS "${host_entry}" "${TOWER_BOOTSTRAP_COMPILER}" VERBATIM)
    add_custom_command(OUTPUT native_opcode_runtime.o
      COMMAND "${CMAKE_C_COMPILER}" --target=wasm32-unknown-unknown -O2 -c "${guest_runtime}" -o native_opcode_runtime.o
      DEPENDS "${guest_runtime}" VERBATIM)
    add_custom_command(OUTPUT native_opcode_host.o COMMAND "${sdk_bin}/wasm-ld" -r
      native_opcode_entry.o native_opcode_runtime.o "${guest_libc}" -o native_opcode_host.o
      DEPENDS native_opcode_entry.o native_opcode_runtime.o "${guest_libc}" VERBATIM)
    add_custom_target(tower-native-opcode-host ALL DEPENDS native_opcode_host.o)
    # import dynamic: the runtime a browser program with dynamic imports links,
    # with the compiler front end, the interpreters, the guest runtime and libc.
    tower_runtime_object(dynamic-browser-session "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/compiler/units/dynamic_browser.tower" wasm32-unknown-unknown)
    set(dynamic_browser_inputs "${dynamic-browser-session_OBJECT}")
    foreach(library IN ITEMS tower-compiler-parser-nodes tower-compiler-semantics tower-compiler-entities tower-compiler-utilities tower-compiler-interpreter)
      list(APPEND dynamic_browser_inputs "$<TARGET_PROPERTY:${library},INTERFACE_SOURCES>")
    endforeach()
    execute_process(COMMAND "${CMAKE_C_COMPILER}" --print-libgcc-file-name
      OUTPUT_VARIABLE guest_builtins OUTPUT_STRIP_TRAILING_WHITESPACE COMMAND_ERROR_IS_FATAL ANY)
    # An archive, so the program's link takes only the members it reaches.
    add_custom_command(OUTPUT dynamic-wasm32.a
      COMMAND "${CMAKE_COMMAND}" -E rm -f dynamic-wasm32.a
      COMMAND "${sdk_bin}/llvm-ar" rcs dynamic-wasm32.a ${dynamic_browser_inputs} native_opcode_runtime.o
      COMMAND "${sdk_bin}/llvm-ar" qL dynamic-wasm32.a "${guest_libc}" "${guest_builtins}"
      COMMAND "${sdk_bin}/llvm-ar" s dynamic-wasm32.a
      DEPENDS ${dynamic_browser_inputs} native_opcode_runtime.o "${guest_libc}" "${guest_builtins}" COMMAND_EXPAND_LISTS VERBATIM)
    add_custom_target(tower-dynamic-browser-host ALL DEPENDS dynamic-wasm32.a)
  endif()
  include(cmake/TowerWorkTests.cmake)
  if(TOWER_BROWSER_LLVM)
    # The editable interpreter object is shared with the IDE; compile-only
    # reactors supply invocation-owned callbacks instead of the IDE host.
    get_property(triple GLOBAL PROPERTY TOWER_COMPILER_TRIPLE)
    tower_runtime_object(tower-compiler-invocation-host "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/host/invocation_execution.tower" "${triple}")
    set(TOWER_LLVM_SOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/third_party/llvm-project" CACHE PATH "LLVM source checkout")
    include_directories(${TOWER_LLVM_SOURCE_DIR}/wasi-include)
    if(TOWER_BROWSER_CROSS)
      set(LLVM_TARGETS_TO_BUILD "WebAssembly;X86;AArch64" CACHE STRING "" FORCE)
    else()
      set(LLVM_TARGETS_TO_BUILD WebAssembly CACHE STRING "" FORCE)
    endif()
    set(LLVM_HOST_TRIPLE wasm32-unknown-wasi CACHE STRING "" FORCE)
    set(LLVM_DEFAULT_TARGET_TRIPLE wasm32-unknown-wasi CACHE STRING "" FORCE)
    set(LLVM_ENABLE_THREADS OFF CACHE BOOL "" FORCE)
    set(LLVM_ENABLE_EH OFF CACHE BOOL "" FORCE)
    set(LLVM_ENABLE_ZLIB OFF CACHE BOOL "" FORCE)
    set(LLVM_ENABLE_ZSTD OFF CACHE BOOL "" FORCE)
    set(LLVM_ENABLE_LIBXML2 OFF CACHE BOOL "" FORCE)
    set(LLVM_ENABLE_TERMINFO OFF CACHE BOOL "" FORCE)
    set(LLVM_ENABLE_LIBEDIT OFF CACHE BOOL "" FORCE)
    set(LLVM_ENABLE_BACKTRACES OFF CACHE BOOL "" FORCE)
    set(LLVM_INCLUDE_TESTS OFF CACHE BOOL "" FORCE)
    set(LLVM_INCLUDE_EXAMPLES OFF CACHE BOOL "" FORCE)
    set(LLVM_INCLUDE_BENCHMARKS OFF CACHE BOOL "" FORCE)
    set(LLVM_INCLUDE_TOOLS ON CACHE BOOL "" FORCE)
    set(LLVM_ENABLE_PROJECTS "" CACHE STRING "" FORCE)
    set(LLVM_BUILD_TOOLS OFF CACHE BOOL "" FORCE)
    set(LLVM_INCLUDE_UTILS OFF CACHE BOOL "" FORCE)
    set(LLVM_ENABLE_PIC OFF CACHE BOOL "" FORCE)
    set(LLVM_BUILD_LLVM_DYLIB OFF CACHE BOOL "" FORCE)
    # This checkout's WASI support predates the SDK's uppercase platform name.
    set(tower_sdk_system_name "${CMAKE_SYSTEM_NAME}")
    set(CMAKE_SYSTEM_NAME Wasi)
    add_subdirectory(${TOWER_LLVM_SOURCE_DIR}/llvm third_party/llvm-project/llvm)
    set(CMAKE_SYSTEM_NAME "${tower_sdk_system_name}")
    function(tower_llvm_reactor name output)
      add_executable(${name})
      target_include_directories(${name} PRIVATE ${TOWER_LLVM_SOURCE_DIR}/llvm/include ${CMAKE_CURRENT_BINARY_DIR}/third_party/llvm-project/llvm/include
        "${CMAKE_CURRENT_BINARY_DIR}")
      set_target_properties(${name} PROPERTIES LINKER_LANGUAGE CXX)
      target_sources(${name} PRIVATE "${tower-compiler-invocation-host_OBJECT}")
      target_link_libraries(${name} PRIVATE tower-compiler-interpreter tower-compiler-parser-nodes tower-compiler-semantics tower-compiler-entities tower-compiler-utilities tower-compiler-memory)
      target_compile_options(${name} PRIVATE -fno-exceptions -UNDEBUG)
      target_link_options(${name} PRIVATE --tower-reactor=llvm)
      target_link_libraries(${name} PRIVATE LLVMCore LLVMWebAssemblyCodeGen LLVMWebAssemblyAsmParser LLVMWebAssemblyDisassembler LLVMMCDisassembler LLVMPasses)
      set_target_properties(${name} PROPERTIES OUTPUT_NAME ${output} SUFFIX .wasm)
    endfunction()
    tower_llvm_reactor(tower-browser-llvm tower-llvm)
    target_compile_definitions(tower-browser-llvm PRIVATE TOWER_LLVM_WASM_ONLY=1)
    if(TOWER_BROWSER_CROSS)
      # The editable project links only the services the browser calls. The
      # distributed cross compiler additionally exports the offline driver.
      tower_llvm_reactor(tower-browser-cross tower-cross)
      tower_llvm_reactor(tower-release-cross tower-release)
      foreach(cross IN ITEMS tower-browser-cross tower-release-cross)
        target_compile_definitions(${cross} PRIVATE TOWER_BROWSER_CROSS=1)
        target_link_libraries(${cross} PRIVATE LLVMX86CodeGen LLVMX86AsmParser LLVMAArch64CodeGen LLVMX86Disassembler LLVMAArch64Disassembler LLVMMCDisassembler)
      endforeach()
    endif()
  endif()
  cmake_language(DEFER CALL tower_wasi_linker)
  return()
endif()

option(TOWER_PARSER_ONLY "Build native parser tests without LLVM or WASI" OFF)
if(TOWER_PARSER_ONLY)
  tower_compiler_utilities()
  tower_compiler_parser_nodes()
  target_compile_definitions(tower-compiler-memory PRIVATE TOWER_COMPILER_MEMORY_TESTS=1)
  tower_compiler_interpreter()
  add_executable(tower-parser-tests)
  set_target_properties(tower-parser-tests PROPERTIES LINKER_LANGUAGE CXX)
  if(CMAKE_CXX_COMPILER_TARGET MATCHES "^wasm")
    target_compile_options(tower-parser-tests PRIVATE "-ffile-prefix-map=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding=source")
  endif()
  include(cmake/TowerParserMain.cmake)
  target_link_libraries(tower-parser-tests PRIVATE tower-compiler-parser-nodes tower-compiler-semantics tower-compiler-entities tower-compiler-utilities tower-compiler-memory)
  if(MSVC)
    string(REPLACE "/EHsc" "" CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS}")
    target_compile_options(tower-parser-tests PRIVATE /utf-8 /UNDEBUG)
    target_compile_definitions(tower-parser-tests PRIVATE _HAS_EXCEPTIONS=0)
  else()
    target_compile_options(tower-parser-tests PRIVATE -UNDEBUG -fno-exceptions)
  endif()
  enable_testing()
  include(cmake/TowerUtilityTests.cmake)
  include(cmake/TowerParserServiceTests.cmake)
  include(cmake/TowerParserFormatTests.cmake)
  include(cmake/TowerSyntaxPayloadTests.cmake)
  include(cmake/TowerReaderTests.cmake)
  tower_syntax_test_runner()
  include(cmake/TowerValidationTests.cmake)
  include(cmake/TowerSyntaxEmissionTests.cmake)
  add_test(NAME tower-parser-tests COMMAND tower-parser-tests)
  add_test(NAME tower-foreach-example COMMAND tower-parser-tests --parse
    "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/examples/foreach.tower")
  set_tests_properties(tower-parser-tests tower-foreach-example PROPERTIES
    WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
  include(cmake/TowerRegexTests.cmake)
  include(cmake/TowerLexiconTests.cmake)
  include(cmake/TowerLRGrammarTests.cmake)
  include(cmake/TowerLRAnalysisTests.cmake)
  if(NOT CMAKE_CROSSCOMPILING)
    include(cmake/TowerProofTests.cmake)
    # Selected native cases encode the driver's --jobs argument in the test
    # name. Charge that width to CTest. Keep the aggregate fixtures exclusive.
    get_property(core_tests DIRECTORY PROPERTY TESTS)
    foreach(test IN LISTS core_tests)
      if(test MATCHES "-jobs-([1-9][0-9]*)$")
        set_property(TEST "${test}" PROPERTY PROCESSORS "${CMAKE_MATCH_1}")
      elseif(test MATCHES "^tower-proof-" AND NOT test MATCHES "^tower-proof-lean-")
        # Each Foundation export or rejection runs one checker with
        # private state and writes only to its own output streams.
        # Keep the file-producing Lean audits exclusive.
        set_property(TEST "${test}" PROPERTY PROCESSORS 1)
      else()
        set_property(TEST "${test}" PROPERTY RUN_SERIAL TRUE)
      endif()
    endforeach()
  endif()
  include(cmake/TowerInterpreterTests.cmake)
  include(cmake/TowerParserEvaluation.cmake)
  if(CMAKE_CXX_COMPILER_TARGET MATCHES "^wasm")
    cmake_language(DEFER CALL tower_wasi_linker)
  endif()
  return()
endif()

message(FATAL_ERROR "Select TOWER_NATIVE, TOWER_BROWSER or TOWER_PARSER_ONLY. The obsolete constant-return LLVM scaffolding target has been retired.")
