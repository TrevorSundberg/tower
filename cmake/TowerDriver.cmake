# Tower CLI integration with explicit target libc bindings.
option(TOWER_DRIVER_TESTS "Build Tower CLI policy and process tests" OFF)
option(TOWER_C_OUTPUT_TESTS "Register C-output tests (requires Clang/GCC and 32-bit hosted libraries)" OFF)
if(TOWER_C_OUTPUT_TESTS AND NOT TOWER_DRIVER_TESTS)
  message(FATAL_ERROR "TOWER_C_OUTPUT_TESTS requires TOWER_DRIVER_TESTS")
endif()
include("${CMAKE_CURRENT_LIST_DIR}/TowerExecutionTests.cmake")
if(TOWER_DRIVER_TESTS OR TOWER_EXECUTION_TESTS OR TOWER_BACKEND_TESTS)
  enable_testing()
endif()

include("${CMAKE_CURRENT_LIST_DIR}/TowerDriverLinkTests.cmake")

function(tower_driver_guest_selections)
  if(NOT TARGET tower-driver-request-services)
    return()
  endif()
  get_property(triple GLOBAL PROPERTY TOWER_COMPILER_TRIPLE)
  tower_guest_runtime(native-test-libc "${triple}" posix ON UNINSTRUMENTED)
  get_property(guest GLOBAL PROPERTY TOWER_GUEST_native-test-libc_OBJECT)
  # The request services provide driver I/O. The guest owns its allocator and
  # links the same descriptor and directory calls as the standalone driver tests.
  tower_runtime_object(driver-posix-capture "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/driver_posix_capture.tower" "${triple}")
  add_custom_target(tower-driver-formatting-support DEPENDS "${driver-posix-capture_OBJECT}"
    tower-guest-native-test-libc tower-driver-request-services tower-selected-test-count)
  add_dependencies(tower-driver-tests tower-driver-formatting-support)
  set(guest_args
    --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
    --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower"
    --test-native-runtime "${guest}" --link "${driver-posix-capture_OBJECT}" --link "$<TARGET_FILE:tower-driver-request-services>"
    --link "-Wl,-rpath,$<TARGET_FILE_DIR:tower-driver-request-services>")
  # The owner also discovers 7 digest, 5 decimal and 3 hexadecimal tests.
  tower_native_test_selections(driver-formatting driver_formatting "24 tests" "9 tests" ${guest_args})
  foreach(selection IN ITEMS owner direct)
    foreach(jobs IN ITEMS 1 4)
      set(name "tower-driver-formatting-${selection}-jobs-${jobs}")
      set(work "${CMAKE_CURRENT_BINARY_DIR}/${name}")
      file(MAKE_DIRECTORY "${work}/tmp")
      set_tests_properties("${name}" PROPERTIES WORKING_DIRECTORY "${work}"
        ENVIRONMENT "TMPDIR=${work}/tmp;TOWER_FORMAT_COMPILER=$<TARGET_FILE:towerc>;TOWER_FORMAT_LIBRARY=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
    endforeach()
  endforeach()
  if(TOWER_C_OUTPUT_TESTS)
    foreach(mode IN ITEMS backend profiles)
      set(unit driver_c_cases)
      if(mode STREQUAL "profiles")
        set(unit driver_c_validation)
      endif()
      set(entry "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/${unit}_test.tower")
      set(name "tower-driver-c-${mode}-direct")
      set(work "${CMAKE_CURRENT_BINARY_DIR}/${name}")
      file(MAKE_DIRECTORY "${work}/tmp")
      add_test(NAME "${name}" COMMAND "${CMAKE_COMMAND}" -E env --unset=TOWER_C_FILTER
        "$<TARGET_FILE:tower-selected-test-count>" "1 test passed for ${entry}"
        "${TOWER_BOOTSTRAP_COMPILER}" --test "${entry}" --jobs "${TOWER_COMPILER_JOBS}" --test-details ${guest_args})
      set_tests_properties("${name}" PROPERTIES TIMEOUT 1200 WORKING_DIRECTORY "${work}")
      set_property(TEST "${name}" PROPERTY ENVIRONMENT "TMPDIR=${work}/tmp"
        "TOWER_C_COMPILER=$<TARGET_FILE:towerc>" "TOWER_C_LIBRARY=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding"
        "TOWER_C_CLANG=${TOWER_C_CLANG}" "TOWER_C_GCC=${TOWER_C_GCC}"
        "TOWER_C_CLANGXX=${TOWER_C_CLANGXX}" "TOWER_C_GXX=${TOWER_C_GXX}")
    endforeach()
  endif()
  tower_driver_file_selections("${guest}" "${driver-posix-capture_OBJECT}")
endfunction()

function(tower_driver_integrate)
  if(NOT TARGET towerc)
    return()
  endif()
  get_property(triple GLOBAL PROPERTY TOWER_COMPILER_TRIPLE)
  tower_guest_native_resources("${triple}")
  if(NOT triple MATCHES "^(x86_64|aarch64|arm64)-.*(linux|windows-msvc|darwin|apple)")
    message(FATAL_ERROR "Revalidate the driver libc ABI for this host target: ${triple}")
  endif()
  set(platform posix)
  set(profile linux)
  set(architecture x64)
  if(triple MATCHES "^(aarch64|arm64)-")
    set(architecture arm64)
  endif()
  set(stat_profile linux_${architecture})
  if(triple MATCHES "windows")
    set(platform windows)
    set(profile windows_arguments)
  elseif(triple MATCHES "darwin|apple")
    set(profile macos)
    set(stat_profile macos_${architecture})
  endif()
  set(input "${CMAKE_CURRENT_BINARY_DIR}/tower_driver.tower")
  set(source "import tower;\n")
  foreach(name IN ITEMS support timing windows_arguments ${platform} ${profile} link prepare)
    set(path "host.driver_${name}")
    string(APPEND source "import ${path};\n")
  endforeach()
  set_property(GLOBAL PROPERTY TOWER_DRIVER_SOURCE "${source}")
  set(path_bindings "import host.driver_paths_${platform};\n")
  if(platform STREQUAL "posix")
    string(APPEND path_bindings "import host.driver_stat_${stat_profile};\n")
  endif()
  set(production_source "${source}${path_bindings}")
  set_property(GLOBAL PROPERTY TOWER_DRIVER_IO_SOURCE
    "import host.driver_${platform};\nimport host.driver_${profile};\n${path_bindings}")
  if(triple MATCHES "^x86_64-.*linux.*gnu")
    set(input "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/compiler/units/driver_linux_x64.tower")
  else()
    file(GENERATE OUTPUT "${input}" CONTENT "${production_source}import host.script_package_unsupported;\nimport host.driver_entry;\n")
  endif()
  set_property(GLOBAL PROPERTY TOWER_DRIVER_PRODUCTION_SOURCE "${production_source}")
  cmake_language(DEFER CALL tower_execution_tests)
  tower_runtime_object(tower-driver "${input}" "${triple}")
  tower_runtime_object(tower-shader-emission "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/backend/shader_emission.tower" "${triple}")
  target_sources(towerc PRIVATE "${tower-driver_OBJECT}" "${tower-shader-emission_OBJECT}")
  if(NOT CMAKE_CROSSCOMPILING AND triple MATCHES "^x86_64-.*linux.*gnu" AND TARGET tower-backend-native)
    # The serial disk client has its own process entry and reuses the driver
    # diagnostics and platform services. Build only on explicit request.
    set(platform_input "${CMAKE_CURRENT_BINARY_DIR}/retained_unit_platform.tower")
    file(GENERATE OUTPUT "${platform_input}" CONTENT "${production_source}import host.driver_execution;\n")
    tower_runtime_object(retained-unit-platform "${platform_input}" "${triple}")
    tower_runtime_object(retained-unit-driver "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_units/driver.tower" "${triple}")
    add_executable(tower-retained-units EXCLUDE_FROM_ALL "${retained-unit-driver_OBJECT}" "${retained-unit-platform_OBJECT}")
    set_target_properties(tower-retained-units PROPERTIES LINKER_LANGUAGE CXX)
    get_target_property(client_libraries towerc LINK_LIBRARIES)
    target_link_libraries(tower-retained-units PRIVATE ${client_libraries})
    set(script_root "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/examples/script_import")
    set(script_package "${CMAKE_CURRENT_BINARY_DIR}/script_import")
    tower_runtime_object(script-session "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/compiler/units/script_linux_x64.tower" "${triple}" --imports temporal-frame-v1)
    tower_runtime_object(temporal-frame "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/library/temporal_history.tower" "${triple}")
    add_library(tower-script-service STATIC "${script-session_OBJECT}" "${temporal-frame_OBJECT}"
      "${CMAKE_CURRENT_BINARY_DIR}/tower-compiler-host.o" "${CMAKE_CURRENT_BINARY_DIR}/tower_work_host.o")
    target_link_libraries(tower-script-service PRIVATE tower-compiler-parser-nodes tower-compiler-semantics
      tower-compiler-entities tower-compiler-utilities tower-compiler-interpreter)
    set_target_properties(tower-script-service PROPERTIES LINKER_LANGUAGE C PREFIX "" OUTPUT_NAME "script-linux-x64"
      ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/share/tower")
    tower_runtime_object(script-native-session "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/compiler/units/script_native_linux_x64.tower" "${triple}" --imports temporal-frame-v1)
    get_property(registry GLOBAL PROPERTY TOWER_TARGET_REGISTRY_RUNTIME)
    add_library(tower-script-native-service STATIC "${script-native-session_OBJECT}" "${CMAKE_CURRENT_BINARY_DIR}/tower-backend-native.o" "${registry}")
    set_target_properties(tower-script-native-service PROPERTIES LINKER_LANGUAGE C PREFIX "" OUTPUT_NAME "script-native-linux-x64"
      ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/share/tower")
    add_dependencies(towerc tower-script-service tower-script-native-service)
    # ScriptWatch imports the byte implementation. Supply both utility modules
    # in the client unit so the link has exactly one provider of each symbol.
    set(script_libraries ${client_libraries})
    list(REMOVE_ITEM script_libraries tower-compiler-utilities)
    foreach(client IN ITEMS host checks bridge)
      if(client STREQUAL "host")
        set(module examples.script_import.host)
      elseif(client STREQUAL "bridge")
        set(module tests.script_watch_resolver_checks)
      else()
        set(module tests.script_import_checks)
      endif()
      set(script_entry "${CMAKE_CURRENT_BINARY_DIR}/script_${client}.tower")
      file(GENERATE OUTPUT "${script_entry}" CONTENT "${production_source}import host.driver_execution;\nimport library.bytes;\nimport compiler.utf8;\nimport ${module};\n")
      tower_runtime_object(script-${client} "${script_entry}" "${triple}")
      set(client_object "${script-${client}_OBJECT}")
      if(client STREQUAL "bridge")
        set(client_object "${CMAKE_CURRENT_BINARY_DIR}/script-bridge-fault.o")
        add_custom_command(OUTPUT "${client_object}" COMMAND "${CMAKE_LINKER}" -r --wrap=tower_reallocate --wrap=inotify_add_watch
          "${script-bridge_OBJECT}" -o "${client_object}" DEPENDS "${script-bridge_OBJECT}" VERBATIM)
      endif()
      add_executable(tower-script-${client} EXCLUDE_FROM_ALL "${client_object}")
      set_target_properties(tower-script-${client} PROPERTIES LINKER_LANGUAGE CXX)
      target_link_libraries(tower-script-${client} PRIVATE ${script_libraries})
      target_link_options(tower-script-${client} PRIVATE "-Wl,--export-dynamic-symbol=script_resolve_worker")
    endforeach()
    foreach(hook IN ITEMS load store move)
      foreach(client IN ITEMS host checks bridge)
        target_link_options(tower-script-${client} PRIVATE "-Wl,--export-dynamic-symbol=temporal_record_${hook}")
      endforeach()
    endforeach()
    if(TOWER_DRIVER_TESTS OR TOWER_EXECUTION_TESTS)
      set(watch_project "${CMAKE_CURRENT_BINARY_DIR}/native_watch_app")
      file(MAKE_DIRECTORY "${watch_project}/install")
      configure_file(scaffolding/tests/script_native_watch_app.tower "${watch_project}/program.tower" COPYONLY)
      foreach(asset IN ITEMS scripts/score.tower scripts/offset.tower scripts/score.tower.input)
        configure_file("${script_root}/${asset}" "${watch_project}/${asset}" COPYONLY)
      endforeach()
      set(scalar_install "${CMAKE_CURRENT_BINARY_DIR}/native_scalar_app")
      file(MAKE_DIRECTORY "${scalar_install}")
      add_test(NAME tower-script-scalar-package COMMAND "$<TARGET_FILE:towerc>" "${script_root}/scalar/checks.tower"
        --cc "${CMAKE_C_COMPILER}" --sysroot "${CMAKE_SYSROOT}" -o "${scalar_install}/checks")
      set_tests_properties(tower-script-scalar-package PROPERTIES FIXTURES_REQUIRED script-import-watch FIXTURES_SETUP native-scalar-app)
      add_test(NAME tower-script-scalar-import COMMAND "${scalar_install}/checks")
      set_tests_properties(tower-script-scalar-import PROPERTIES FIXTURES_REQUIRED native-scalar-app WORKING_DIRECTORY "${scalar_install}"
        TIMEOUT 60 LABELS "native;focused;script-package")
      add_test(NAME tower-script-native-app-package COMMAND "$<TARGET_FILE:towerc>" "${watch_project}/program.tower"
        --cc "${CMAKE_C_COMPILER}" --sysroot "${CMAKE_SYSROOT}" -o "${watch_project}/install/app")
      set_tests_properties(tower-script-native-app-package PROPERTIES FIXTURES_REQUIRED script-import-watch FIXTURES_SETUP native-watch-app)
      add_test(NAME tower-script-native-app COMMAND "${watch_project}/install/app")
      set_tests_properties(tower-script-native-app PROPERTIES FIXTURES_REQUIRED native-watch-app TIMEOUT 30 LABELS "native;focused;script-package")
      add_test(NAME tower-script-package-rollback COMMAND "$<TARGET_FILE:tower-script-checks>" --package
        "$<TARGET_FILE:towerc>" "${CMAKE_C_COMPILER}" "${CMAKE_SYSROOT}")
      set_tests_properties(tower-script-package-rollback PROPERTIES FIXTURES_REQUIRED script-import-watch LABELS "native;focused;script-package")
      add_test(NAME tower-script-import-watch-build COMMAND "${CMAKE_COMMAND}" --build "${CMAKE_BINARY_DIR}" --target tower-script-bridge tower-script-checks towerc)
      add_test(NAME tower-script-import-watch COMMAND tower-script-bridge)
      add_test(NAME tower-script-import-watch-native COMMAND tower-script-bridge --native)
      set_tests_properties(tower-script-import-watch-build PROPERTIES FIXTURES_SETUP script-import-watch)
      set_tests_properties(tower-script-import-watch tower-script-import-watch-native PROPERTIES FIXTURES_REQUIRED script-import-watch
        TIMEOUT 120 FAIL_REGULAR_EXPRESSION "(^|\n)999(\n|$)")
      set_tests_properties(tower-script-import-watch-build tower-script-import-watch tower-script-import-watch-native PROPERTIES LABELS "native;focused;script-watch")
    endif()
    set_target_properties(tower-script-host PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${script_package}")
    # Runtime inputs stay editable next to the executable. Each source has
    # its own build edge so a change to a dependency refreshes the package.
    foreach(asset IN ITEMS scripts/score.tower scripts/score.tower.input scripts/offset.tower
        share/tower/bedrock.tower share/tower/foundation.tower share/tower/tower.tower
        share/tower/foundation_syntax.tower share/tower/types.tower)
      if(asset MATCHES "^share/tower/(.*)$")
        set(input "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/${CMAKE_MATCH_1}")
      else()
        set(input "${script_root}/${asset}")
      endif()
      get_filename_component(directory "${script_package}/${asset}" DIRECTORY)
      add_custom_command(OUTPUT "${script_package}/${asset}"
        COMMAND "${CMAKE_COMMAND}" -E make_directory "${directory}"
        COMMAND "${CMAKE_COMMAND}" -E copy "${input}" "${script_package}/${asset}"
        DEPENDS "${input}" VERBATIM)
      list(APPEND script_assets "${script_package}/${asset}")
    endforeach()
    add_custom_target(tower-script-assets DEPENDS ${script_assets})
    add_dependencies(tower-script-host tower-script-assets)
    tower_runtime_object(script-static "${script_root}/static_host.tower" "${triple}")
    get_property(static_runtime GLOBAL PROPERTY TOWER_GUEST_host-library_OBJECT)
    add_executable(tower-script-static EXCLUDE_FROM_ALL "${script-static_OBJECT}" "${static_runtime}")
    set_target_properties(tower-script-static PROPERTIES LINKER_LANGUAGE C)
    add_custom_target(check-script-native
      COMMAND "$<TARGET_FILE:tower-script-checks>" --pair-native
      COMMAND "$<TARGET_FILE:tower-script-checks>" --native
      COMMAND "$<TARGET_FILE:tower-script-bridge>" --native
      DEPENDS tower-script-checks tower-script-host tower-script-bridge towerc VERBATIM)
    set(syntax_example "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/script_import_syntax.tower")
    add_custom_target(check-script-import
      COMMAND "$<TARGET_FILE:tower-script-checks>"
      COMMAND "$<TARGET_FILE:tower-script-static>"
      COMMAND "$<TARGET_FILE:tower-script-bridge>"
      COMMAND "$<TARGET_FILE:towerc>" "${syntax_example}" --jobs 1 --emit source -o script_roundtrip.tower
      COMMAND "$<TARGET_FILE:towerc>" script_roundtrip.tower --jobs 1 --interpret
      COMMAND "$<TARGET_FILE:towerc>" "${syntax_example}" --jobs 1 --emit foundation -o script_foundation.tower
      COMMAND "$<TARGET_FILE:towerc>" script_foundation.tower --jobs 1 --interpret-fast
      DEPENDS towerc tower-script-checks tower-script-host tower-script-static tower-script-bridge VERBATIM)
  endif()
  set(narrow_abi_tests OFF)
  if(TOWER_NATIVE AND triple MATCHES "^x86_64-.*linux")
    set(narrow_abi_tests ON)
  endif()
  if((TOWER_DRIVER_TESTS OR (TOWER_EXECUTION_TESTS AND narrow_abi_tests)) AND TARGET tower-guest-native-test)
    include("${CMAKE_CURRENT_FUNCTION_LIST_DIR}/TowerLanguageTestSuite.cmake")
  endif()
  if(TOWER_DRIVER_TESTS)
    if(NOT CMAKE_CROSSCOMPILING AND triple MATCHES "^x86_64-((pc|unknown)-)?linux-gnu$")
      set(fixture "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_scalar")
      set(work "${CMAKE_CURRENT_BINARY_DIR}/temporal-scalar")
      file(MAKE_DIRECTORY "${work}")
      # The entry also runs end to end without CTest. Keep individual test
      # names and prerequisites for filtered and parallel runs.
      add_test(NAME tower-temporal-scalar-project COMMAND towerc "${fixture}/project.tower"
        --jobs 1 -o "${work}/scalar-project")
      set_tests_properties(tower-temporal-scalar-project PROPERTIES FIXTURES_SETUP scalar_project)
      set(scalar_tests tower-temporal-scalar-project)
      foreach(step IN ITEMS recorder bulk-ordinary bulk-rejection ordinary-object ordinary-link ordinary
          tracked-object tracked-link tracked)
        set(test "tower-temporal-scalar-${step}")
        add_test(NAME ${test} COMMAND "${CMAKE_COMMAND}" -E env
          "TOWERC=$<TARGET_FILE:towerc>" "CC=${CMAKE_C_COMPILER}" "TOWER_SCALAR_SOURCE=${fixture}"
          "TOWER_SCALAR_STEP=${step}" "${work}/scalar-project")
        set_tests_properties(${test} PROPERTIES WORKING_DIRECTORY "${work}"
          FIXTURES_REQUIRED scalar_project FIXTURES_SETUP "scalar_${step}")
        list(APPEND scalar_tests ${test})
      endforeach()
      set_property(TEST tower-temporal-scalar-bulk-rejection APPEND PROPERTY FIXTURES_REQUIRED scalar_bulk-ordinary)
      foreach(mode IN ITEMS ordinary tracked)
        set(test "tower-temporal-scalar-${mode}")
        set_property(TEST ${test}-link APPEND PROPERTY FIXTURES_REQUIRED "scalar_${mode}-object" scalar_recorder)
        set_property(TEST ${test} APPEND PROPERTY FIXTURES_REQUIRED "scalar_${mode}-link")
      endforeach()
      set(frame_fixture "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_frame")
      tower_runtime_object(temporal-source-sites "${frame_fixture}/source_sites.tower" "${triple}")
      get_property(site_llvm GLOBAL PROPERTY TOWER_RUNTIME_LLVM_LIBRARY)
      get_property(site_runtime GLOBAL PROPERTY TOWER_GUEST_host-library_OBJECT)
      add_executable(tower-temporal-source-sites "${temporal-source-sites_OBJECT}" "${site_runtime}")
      set_target_properties(tower-temporal-source-sites PROPERTIES LINKER_LANGUAGE C)
      target_link_libraries(tower-temporal-source-sites PRIVATE "${site_llvm}")
      foreach(frame IN ITEMS frame frame-range)
        set(guest "guest")
        set(caller "caller")
        if(frame STREQUAL "frame-range")
          set(guest "range_guest")
          set(caller "range_test")
        endif()
        set(test "tower-temporal-${frame}")
        set(site_outputs "")
        if(frame STREQUAL "frame")
          set(site_outputs --raw-ir "${work}/frame.raw.ll" --optimized-ir "${work}/frame.opt.ll")
          add_test(NAME tower-temporal-frame-source-sites COMMAND tower-temporal-source-sites
            "${frame_fixture}/guest.tower" "${work}/frame.raw.ll" "${work}/frame.opt.ll")
          set_tests_properties(tower-temporal-frame-source-sites PROPERTIES FIXTURES_REQUIRED ${test}-object)
          list(APPEND scalar_tests tower-temporal-frame-source-sites)
        endif()
        add_test(NAME ${test}-object COMMAND towerc "${frame_fixture}/${guest}.tower"
          --library --jobs 1 --execution-profile "${frame_fixture}/execution.profile" ${site_outputs} -o "${work}/${frame}.o")
        set_tests_properties(${test}-object PROPERTIES FIXTURES_SETUP ${test}-object)
        add_test(NAME ${test}-link COMMAND towerc "${frame_fixture}/${caller}.tower" --jobs 1
          --cc "${CMAKE_C_COMPILER}" --link "${work}/${frame}.o" -o "${work}/${frame}-caller")
        set_tests_properties(${test}-link PROPERTIES FIXTURES_REQUIRED ${test}-object FIXTURES_SETUP ${test}-link)
        add_test(NAME ${test}-replay COMMAND "${work}/${frame}-caller")
        set_tests_properties(${test}-replay PROPERTIES FIXTURES_REQUIRED ${test}-link)
        list(APPEND scalar_tests ${test}-object ${test}-link ${test}-replay)
      endforeach()
      foreach(suite IN ITEMS file-frame selected-byte inspector-frame body-snapshot editor-loan)
        string(REPLACE "-" "_" suite_dir "${suite}")
        set(file_fixture "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_${suite_dir}")
        set(file_work "${CMAKE_CURRENT_BINARY_DIR}/temporal-${suite}")
        file(MAKE_DIRECTORY "${file_work}")
        set(test "tower-temporal-${suite}")
        foreach(mode IN ITEMS ordinary framed)
          set(profile_args "")
          if(mode STREQUAL "framed")
            set(profile_args --execution-profile "${frame_fixture}/execution.profile")
          endif()
          add_test(NAME ${test}-${mode} COMMAND towerc "${file_fixture}/guest.tower" --library
            --jobs 1 ${profile_args} -o "${file_work}/${mode}.o")
          set_tests_properties(${test}-${mode} PROPERTIES FIXTURES_SETUP ${test}-${mode})
          list(APPEND scalar_tests ${test}-${mode})
        endforeach()
        add_test(NAME ${test}-link COMMAND towerc "${file_fixture}/checks.tower"
          --jobs 1 --cc "${CMAKE_C_COMPILER}" --link "${file_work}/ordinary.o"
          --link "${file_work}/framed.o" -o "${file_work}/checks")
        set_tests_properties(${test}-link PROPERTIES
          FIXTURES_REQUIRED "${test}-ordinary;${test}-framed" FIXTURES_SETUP temporal_${suite_dir}_exe)
        add_test(NAME ${test}-repair COMMAND "${file_work}/checks")
        set_tests_properties(${test}-repair PROPERTIES FIXTURES_REQUIRED temporal_${suite_dir}_exe)
        if(suite STREQUAL "file-frame")
          set_tests_properties(${test}-repair PROPERTIES ENVIRONMENT "TEMPORAL_FILE=${file_work}/image")
        elseif(suite STREQUAL "inspector-frame")
          set_tests_properties(${test}-repair PROPERTIES ENVIRONMENT "INSPECTOR_MODE=audit")
          add_test(NAME ${test}-full COMMAND "${file_work}/checks")
          set_tests_properties(${test}-full PROPERTIES FIXTURES_REQUIRED temporal_${suite_dir}_exe
            ENVIRONMENT "INSPECTOR_MODE=full")
          list(APPEND scalar_tests ${test}-full)
        endif()
        list(APPEND scalar_tests ${test}-link ${test}-repair)
      endforeach()
      add_test(NAME tower-temporal-body-snapshot-escape COMMAND towerc
        "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_body_snapshot/escape.tower" --jobs 1
        --library --execution-profile "${frame_fixture}/execution.profile" -o "${work}/escape.o")
      set_tests_properties(tower-temporal-body-snapshot-escape PROPERTIES WILL_FAIL TRUE)
      list(APPEND scalar_tests tower-temporal-body-snapshot-escape)
      add_test(NAME tower-temporal-editor-loan-overlap COMMAND towerc
        "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_editor_loan/overlap.tower" --jobs 1
        --library --execution-profile "${frame_fixture}/execution.profile" -o "${work}/overlap.o")
      set_tests_properties(tower-temporal-editor-loan-overlap PROPERTIES WILL_FAIL TRUE)
      list(APPEND scalar_tests tower-temporal-editor-loan-overlap)
      add_test(NAME tower-native-opcode-repair COMMAND "${CMAKE_COMMAND}" -E env
        "PATH=${LLVM_TOOLS_BINARY_DIR}:$ENV{PATH}" bash "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/native_opcodes/run.sh"
        "$<TARGET_FILE:towerc>" "${CMAKE_CURRENT_BINARY_DIR}/native-opcode-check")
      list(APPEND scalar_tests tower-native-opcode-repair)
      set_tests_properties(${scalar_tests}
        PROPERTIES TIMEOUT 90 LABELS "native;focused;temporal")
    endif()
    # Keep fixtures out of the production object and use the Tower guest runtime.
    set(source "${production_source}")
    string(APPEND source "import tests.driver_${platform};\n")
    string(APPEND source "import tests.driver_test_entry;\n")
    set(test_input "${CMAKE_CURRENT_BINARY_DIR}/tower_driver_tests.tower")
    file(GENERATE OUTPUT "${test_input}" CONTENT "${source}")
    set(test_objects "")
    foreach(unit IN ITEMS tests standalone)
      set(unit_input "${test_input}")
      if(unit STREQUAL "standalone")
        set(unit_input "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/driver_standalone.tower")
        if(platform STREQUAL "posix")
          set(unit_input "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/driver_posix_standalone.tower")
        endif()
      endif()
      tower_runtime_object(tower-driver-${unit} "${unit_input}" "${triple}")
      list(APPEND test_objects "${tower-driver-${unit}_OBJECT}")
    endforeach()
    if(TOWER_SANITIZER)
      tower_guest_runtime(driver-tests "${triple}" "${platform}" OFF)
      get_property(guest_runtime GLOBAL PROPERTY TOWER_GUEST_driver-tests_OBJECT)
    else()
      get_property(guest_runtime GLOBAL PROPERTY TOWER_GUEST_host-library_OBJECT)
    endif()
    add_executable(tower-driver-tests "${guest_runtime}" ${test_objects}
      "${CMAKE_CURRENT_BINARY_DIR}/tower-compiler-bytes.o")
    set_target_properties(tower-driver-tests PROPERTIES LINKER_LANGUAGE C)
    add_dependencies(tower-driver-tests towerc)
    if(TARGET tower-temporal-source-sites)
      add_dependencies(tower-driver-tests tower-temporal-source-sites)
    endif()
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-driver-checks")
    get_property(runtime_bind GLOBAL PROPERTY TOWER_RUNTIME_BIND)
    set(runtime_test "")
    if(TARGET tower-runtime-abi-tests)
      add_dependencies(tower-driver-tests tower-runtime-abi-tests)
      set(runtime_test "$<TARGET_FILE:tower-runtime-abi-tests>")
    endif()
    add_test(NAME tower-driver COMMAND tower-driver-tests "$<TARGET_FILE:towerc>" "${runtime_bind}" ${runtime_test})
    set_tests_properties(tower-driver PROPERTIES WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-driver-checks")
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-async-checks")
    add_test(NAME tower-driver-async COMMAND tower-driver-tests --async "$<TARGET_FILE:towerc>")
    set_tests_properties(tower-driver-async PROPERTIES LABELS "native;focused" WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-async-checks")
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-stronghold-checks")
    add_test(NAME tower-driver-stronghold COMMAND tower-driver-tests --stronghold-profile "$<TARGET_FILE:towerc>")
    set_tests_properties(tower-driver-stronghold PROPERTIES LABELS "native;focused" WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-stronghold-checks")
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-stronghold-references")
    add_test(NAME tower-driver-stronghold-references COMMAND tower-driver-tests --stronghold-references "$<TARGET_FILE:towerc>")
    set_tests_properties(tower-driver-stronghold-references PROPERTIES LABELS "native;focused" WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-stronghold-references")
    if(NOT CMAKE_CROSSCOMPILING AND triple MATCHES "^x86_64-((pc|unknown)-)?linux-gnu$")
      file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-stronghold-units")
      add_test(NAME tower-driver-stronghold-units COMMAND tower-driver-tests --stronghold-units "$<TARGET_FILE:towerc>")
      set_tests_properties(tower-driver-stronghold-units PROPERTIES LABELS "native;focused" WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-stronghold-units")
    endif()
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-affected-checks")
    add_test(NAME tower-driver-affected COMMAND tower-driver-tests --affected-tests "$<TARGET_FILE:towerc>")
    set_tests_properties(tower-driver-affected PROPERTIES WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-affected-checks")
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-library-storage-checks")
    add_test(NAME tower-driver-library-storage COMMAND tower-driver-tests --library-storage "$<TARGET_FILE:towerc>")
    set_tests_properties(tower-driver-library-storage PROPERTIES LABELS "native;focused"
      WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-library-storage-checks")
    # library.simd128 kernels for wasm with simd128 (scaffolding/tests/simd_kernels.tower): no operation survives
    # as a call, constant shuffles are wasm's shuffle as in clang, saturating subtraction has LLVM 23's generic form,
    # a 64-bit lane load survives a record copy, and an interleave with zero is an extension.
    set(simd_ir "${CMAKE_CURRENT_BINARY_DIR}/simd-kernels.ll")
    add_test(NAME tower-driver-simd-kernels-ir COMMAND towerc "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/simd_kernels.tower"
      --library --jobs 1 --target wasm32-unknown-unknown --target-features +simd128 --emit llvm-optimized -o "${simd_ir}")
    set_tests_properties(tower-driver-simd-kernels-ir PROPERTIES FIXTURES_SETUP simd_kernels LABELS "native;focused")
    add_test(NAME tower-driver-simd-kernels-inlined COMMAND "${CMAKE_COMMAND}" -E cat "${simd_ir}")
    set_tests_properties(tower-driver-simd-kernels-inlined PROPERTIES FIXTURES_REQUIRED simd_kernels LABELS "native;focused"
      PASS_REGULAR_EXPRESSION "define" FAIL_REGULAR_EXPRESSION "call [^@\n]*@tower\\.fn|tower\\.simd\\.shuffle")
    add_test(NAME tower-driver-simd-kernels-shuffles COMMAND "${CMAKE_COMMAND}" -E cat "${simd_ir}")
    set_tests_properties(tower-driver-simd-kernels-shuffles PROPERTIES FIXTURES_REQUIRED simd_kernels LABELS "native;focused"
      PASS_REGULAR_EXPRESSION "@llvm\\.wasm\\.shuffle\\(")
    add_test(NAME tower-driver-simd-kernels-llvm23 COMMAND "${CMAKE_COMMAND}" -E cat "${simd_ir}")
    set_tests_properties(tower-driver-simd-kernels-llvm23 PROPERTIES FIXTURES_REQUIRED simd_kernels LABELS "native;focused"
      PASS_REGULAR_EXPRESSION "llvm\\.usub\\.sat\\.v16i8" FAIL_REGULAR_EXPRESSION "llvm\\.wasm\\.sub\\.sat")
    add_test(NAME tower-driver-simd-kernels-lane-loads COMMAND "${CMAKE_COMMAND}" -E cat "${simd_ir}")
    set_tests_properties(tower-driver-simd-kernels-lane-loads PROPERTIES FIXTURES_REQUIRED simd_kernels LABELS "native;focused"
      PASS_REGULAR_EXPRESSION "insertelement <2 x i64>" FAIL_REGULAR_EXPRESSION "trunc i64 [^\n]* to i32")
    add_test(NAME tower-driver-simd-kernels-zero-interleave COMMAND "${CMAKE_COMMAND}" -E cat "${simd_ir}")
    set_tests_properties(tower-driver-simd-kernels-zero-interleave PROPERTIES FIXTURES_REQUIRED simd_kernels LABELS "native;focused"
      PASS_REGULAR_EXPRESSION "zext <8 x i8> [^\n]* to <8 x i16>")
    if(TARGET tower-guest-native-test)
      get_property(test_runtime GLOBAL PROPERTY TOWER_GUEST_native-test_OBJECT)
      add_dependencies(tower-driver-tests tower-guest-native-test)
      file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-native-test-checks")
      add_test(NAME tower-driver-native-test-link COMMAND tower-driver-tests --native-test-link "$<TARGET_FILE:towerc>" "${test_runtime}")
      set_tests_properties(tower-driver-native-test-link PROPERTIES WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-native-test-checks")
      if(TARGET tower-selected-test-count AND NOT CMAKE_CROSSCOMPILING AND triple MATCHES "^x86_64-((pc|unknown)-)?linux-gnu$")
        add_dependencies(tower-driver-tests tower-selected-test-count)
        set(options_owner "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/host/driver_options.tower")
        add_test(NAME tower-driver-float-options COMMAND tower-selected-test-count "1 test passed for ${options_owner}"
          "$<TARGET_FILE:towerc>" --test "${options_owner}" --test-suffix _native_test.tower --test-details --jobs 1
          --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
        set_tests_properties(tower-driver-float-options PROPERTIES LABELS "native;focused")
        function(tower_driver_float_tests name suite count)
          set(entry "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/${suite}_test.tower")
          foreach(mode IN LISTS ARGN)
            add_test(NAME tower-driver-${name}-${mode} COMMAND tower-selected-test-count "${count} tests passed for ${entry}"
              "$<TARGET_FILE:towerc>" --test "${entry}" --jobs 1 --test-details
              --numeric-semantics "${mode}" --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower"
              --test-native-runtime "${test_runtime}")
            set_tests_properties(tower-driver-${name}-${mode} PROPERTIES TIMEOUT 60 LABELS "native;focused")
          endforeach()
        endfunction()
        tower_driver_float_tests(f32 f32_lowering 3 native deterministic)
        tower_driver_float_tests(scalar-products scalar_products 2 deterministic)
        tower_driver_float_tests(float-width float_width_conversion 3 deterministic)
        set(native_values "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/float_width_conversion_native_test.tower")
        add_test(NAME tower-driver-native-values-native COMMAND tower-selected-test-count "3 tests passed for ${native_values}"
          "$<TARGET_FILE:towerc>" --test "${native_values}" --test-suffix _native_test.tower --jobs 1 --test-details
          --test-native-runtime "${test_runtime}" --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
        set_tests_properties(tower-driver-native-values-native PROPERTIES LABELS "native;focused")
        set(environment_test "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/f32_lowering_native_test.tower")
        add_test(NAME tower-driver-float-environment COMMAND tower-selected-test-count "1 test passed for ${environment_test}"
          "$<TARGET_FILE:towerc>" --test "${environment_test}" --test-suffix _native_test.tower
          --numeric-semantics deterministic --jobs 1 --test-details --test-native-runtime "${test_runtime}" --link -lm)
        set_tests_properties(tower-driver-float-environment PROPERTIES LABELS "native;focused")
        # A reference helper produces the same answers. Check the ordinary object too.
        foreach(target IN ITEMS "${triple}" wasm32-unknown-unknown x86_64-pc-windows-msvc x86_64-w64-windows-gnu)
          set(comparison_object "${CMAKE_CURRENT_BINARY_DIR}/scalar-comparisons-${target}.o")
          set(check "tower-driver-scalar-comparisons-${target}")
          add_test(NAME "${check}-object" COMMAND towerc
            "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/scalar_comparisons.tower"
            --library --target "${target}" --jobs 1 -o "${comparison_object}")
          set_tests_properties("${check}-object" PROPERTIES FIXTURES_SETUP "${check}" LABELS "native;focused")
          add_test(NAME "${check}-symbols" COMMAND "${LLVM_TOOLS_BINARY_DIR}/llvm-nm" "${comparison_object}")
          set_tests_properties("${check}-symbols" PROPERTIES FIXTURES_REQUIRED "${check}" LABELS "native;focused"
            FAIL_REGULAR_EXPRESSION "tower_strict_float_binary")
        endforeach()
        foreach(semantics IN ITEMS native deterministic)
          set(check "tower-driver-selected-product-${semantics}")
          set(selected_object "${CMAKE_CURRENT_BINARY_DIR}/${check}.o")
          add_test(NAME "${check}-object" COMMAND towerc
            "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/selected_scalar_product.tower"
            --target "${triple}" --emit object --symbol selected_product --object-target "${triple}"
            --numeric-semantics "${semantics}" --jobs 1 -o "${selected_object}")
          set_tests_properties("${check}-object" PROPERTIES FIXTURES_SETUP "${check}" LABELS "native;focused")
          add_test(NAME "${check}-instructions" COMMAND "${LLVM_TOOLS_BINARY_DIR}/llvm-objdump" -dr "${selected_object}")
          if(semantics STREQUAL "native")
            set(instruction "mulss")
            set(forbidden "product_sum64|mxcsr|tower_strict_float")
          else()
            set(instruction "stmxcsr")
            set(forbidden "product_sum64|tower_strict_float_binary")
          endif()
          set_tests_properties("${check}-instructions" PROPERTIES FIXTURES_REQUIRED "${check}" LABELS "native;focused"
            PASS_REGULAR_EXPRESSION "${instruction}" FAIL_REGULAR_EXPRESSION "${forbidden}")
        endforeach()
        set(shift_test "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/dynamic_shift_words_test.tower")
        add_test(NAME tower-driver-dynamic-shift-values COMMAND tower-selected-test-count "1 test passed for ${shift_test}"
          "$<TARGET_FILE:towerc>" --test "${shift_test}" --jobs 1 --test-details --test-native-runtime "${test_runtime}")
        set(shift_ir "${CMAKE_CURRENT_BINARY_DIR}/dynamic-shift-words.ll")
        add_test(NAME tower-driver-dynamic-shift-ir COMMAND towerc
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/dynamic_shift_words.tower" --library --jobs 1 --emit llvm-optimized -o "${shift_ir}")
        set_tests_properties(tower-driver-dynamic-shift-ir PROPERTIES FIXTURES_SETUP dynamic_shift LABELS "native;focused")
        add_test(NAME tower-driver-dynamic-shift-shape COMMAND "${CMAKE_COMMAND}" -E cat "${shift_ir}")
        set_tests_properties(tower-driver-dynamic-shift-shape PROPERTIES FIXTURES_REQUIRED dynamic_shift LABELS "native;focused"
          PASS_REGULAR_EXPRESSION "lshr i64" FAIL_REGULAR_EXPRESSION " phi |br label|br i1|sdiv ")
        # A signed shift by a constant is one arithmetic shift, not a biased unsigned division.
        set(signed_shift_test "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/signed_shift_constants_test.tower")
        add_test(NAME tower-driver-signed-shift-values COMMAND tower-selected-test-count "1 test passed for ${signed_shift_test}"
          "$<TARGET_FILE:towerc>" --test "${signed_shift_test}" --jobs 1 --test-details --test-native-runtime "${test_runtime}")
        set_tests_properties(tower-driver-signed-shift-values PROPERTIES LABELS "native;focused")
        set(signed_shift_ir "${CMAKE_CURRENT_BINARY_DIR}/signed-shift-constants.ll")
        add_test(NAME tower-driver-signed-shift-ir COMMAND towerc
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/signed_shift_constants.tower" --library --target wasm32-unknown-unknown --jobs 1 --emit llvm-optimized -o "${signed_shift_ir}")
        set_tests_properties(tower-driver-signed-shift-ir PROPERTIES FIXTURES_SETUP signed_shift LABELS "native;focused")
        add_test(NAME tower-driver-signed-shift-shape COMMAND "${CMAKE_COMMAND}" -E cat "${signed_shift_ir}")
        set_tests_properties(tower-driver-signed-shift-shape PROPERTIES FIXTURES_REQUIRED signed_shift LABELS "native;focused"
          PASS_REGULAR_EXPRESSION "ashr i32 %[^,]+, 1\n" FAIL_REGULAR_EXPRESSION "udiv|lshr|xor i")
        # Under --address-semantics object, wasm without simd128 copies 9 to 16 constant bytes with two words at folded offsets.
        set(small_copies_ir "${CMAKE_CURRENT_BINARY_DIR}/small-copies.ll")
        add_test(NAME tower-driver-small-copies-ir COMMAND towerc
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/small_copies.tower" --library --target wasm32-unknown-unknown --address-semantics object --jobs 1 --emit llvm-optimized -o "${small_copies_ir}")
        set_tests_properties(tower-driver-small-copies-ir PROPERTIES FIXTURES_SETUP small_copies LABELS "native;focused")
        add_test(NAME tower-driver-small-copies-shape COMMAND "${CMAKE_COMMAND}" -E cat "${small_copies_ir}")
        set_tests_properties(tower-driver-small-copies-shape PROPERTIES FIXTURES_REQUIRED small_copies LABELS "native;focused"
          PASS_REGULAR_EXPRESSION "getelementptr inbounds i8, ptr %[^,]+, i32 8\n" FAIL_REGULAR_EXPRESSION "llvm[.]mem(move|cpy)")
        # A width hint would let LLVM reassociate the float sum; the scaling loop keeps it.
        set(reduction_ir "${CMAKE_CURRENT_BINARY_DIR}/float-reduction-order.ll")
        add_test(NAME tower-driver-float-reduction-ir COMMAND towerc
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/float_reduction_order.tower" --library --target "${triple}" --jobs 1 --emit llvm-optimized -o "${reduction_ir}")
        set_tests_properties(tower-driver-float-reduction-ir PROPERTIES FIXTURES_SETUP float_reduction LABELS "native;focused")
        add_test(NAME tower-driver-float-reduction-shape COMMAND "${CMAKE_COMMAND}" -E cat "${reduction_ir}")
        set_tests_properties(tower-driver-float-reduction-shape PROPERTIES FIXTURES_REQUIRED float_reduction LABELS "native;focused"
          PASS_REGULAR_EXPRESSION "fmul <8 x float>" FAIL_REGULAR_EXPRESSION "vector[.]reduce[.]fadd|fadd <")
        # External C callers can link the four hardware conversions without a Tower runtime.
        set(width_object "${CMAKE_CURRENT_BINARY_DIR}/tower-float-width.o")
        add_test(NAME tower-driver-float-width-object COMMAND towerc
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/float_width_conversion.tower"
          --library --target "${triple}" --jobs 1 -o "${width_object}")
        set_tests_properties(tower-driver-float-width-object PROPERTIES FIXTURES_SETUP float_width_object LABELS "native;focused")
        add_test(NAME tower-driver-float-width-external-link COMMAND "${CMAKE_C_COMPILER}"
          -shared -Wl,-z,defs "${width_object}" -o "${CMAKE_CURRENT_BINARY_DIR}/libtower-float-width.so")
        set_tests_properties(tower-driver-float-width-external-link PROPERTIES FIXTURES_REQUIRED float_width_object LABELS "native;focused")
        set(wasm_width_object "${CMAKE_CURRENT_BINARY_DIR}/tower-wasm-float-width.o")
        add_test(NAME tower-driver-wasm-float-width-object COMMAND towerc
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/float_width_conversion.tower"
          --library --target wasm32-unknown-unknown --jobs 1 -o "${wasm_width_object}")
        set_tests_properties(tower-driver-wasm-float-width-object PROPERTIES FIXTURES_SETUP wasm_width LABELS "native;focused")
        add_test(NAME tower-driver-wasm-float-width-symbols COMMAND "${LLVM_TOOLS_BINARY_DIR}/llvm-nm" -u "${wasm_width_object}")
        set_tests_properties(tower-driver-wasm-float-width-symbols PROPERTIES FIXTURES_REQUIRED wasm_width LABELS "native;focused"
          FAIL_REGULAR_EXPRESSION "tower_strict_float_convert")
      endif()
    endif()
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-codegen-policy-checks")
    add_test(NAME tower-driver-codegen-policies COMMAND tower-driver-tests --codegen-policies "$<TARGET_FILE:towerc>")
    set_tests_properties(tower-driver-codegen-policies PROPERTIES LABELS "native;focused"
      WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-codegen-policy-checks")
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-module-path-checks")
    add_test(NAME tower-driver-module-paths COMMAND tower-driver-tests --module-paths
      "$<TARGET_FILE:towerc>" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
    set_tests_properties(tower-driver-module-paths PROPERTIES
      WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-module-path-checks")
    set(format_work "${CMAKE_CURRENT_BINARY_DIR}/tower-format-driver-checks")
    file(MAKE_DIRECTORY "${format_work}/tmp")
    add_test(NAME tower-driver-formatting COMMAND tower-driver-tests --formatting
      "$<TARGET_FILE:towerc>" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
    set_tests_properties(tower-driver-formatting PROPERTIES
      WORKING_DIRECTORY "${format_work}" ENVIRONMENT "TMPDIR=${format_work}/tmp")
    if(platform STREQUAL "posix")
      file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-work-view-checks")
      add_test(NAME tower-work-view-invalid-dispose COMMAND tower-driver-tests --work-view-invalid-dispose
        "$<TARGET_FILE:towerc>" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/work_view_invalid_dispose.tower")
      set_tests_properties(tower-work-view-invalid-dispose PROPERTIES
        WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-work-view-checks")
    endif()
    foreach(check IN ITEMS native package)
      file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-${check}-differential-checks")
      add_test(NAME tower-driver-${check}-differential COMMAND tower-driver-tests --${check}-differential
        "$<TARGET_FILE:towerc>" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
      set_tests_properties(tower-driver-${check}-differential PROPERTIES TIMEOUT 1200
        WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-${check}-differential-checks")
    endforeach()
    if(TOWER_C_OUTPUT_TESTS)
      find_program(TOWER_C_CLANG NAMES clang-19 clang REQUIRED)
      find_program(TOWER_C_GCC NAMES gcc REQUIRED)
      find_program(TOWER_C_CLANGXX NAMES clang++-19 clang++ REQUIRED)
      find_program(TOWER_C_GXX NAMES g++ REQUIRED)
      foreach(check IN ITEMS backend profiles)
        file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-c-${check}-checks")
        add_test(NAME tower-driver-c-${check} COMMAND tower-driver-tests --c-${check}
          "$<TARGET_FILE:towerc>" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding"
          "${TOWER_C_CLANG}" "${TOWER_C_GCC}" "${TOWER_C_CLANGXX}" "${TOWER_C_GXX}")
        set_tests_properties(tower-driver-c-${check} PROPERTIES TIMEOUT 1200
          WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-c-${check}-checks")
      endforeach()
    endif()
    include("${CMAKE_CURRENT_FUNCTION_LIST_DIR}/TowerDriverRequestTests.cmake")
    cmake_language(DEFER CALL tower_driver_request_tests)
    cmake_language(DEFER CALL tower_driver_guest_selections)
  endif()
endfunction()
cmake_language(DEFER CALL tower_driver_integrate)
