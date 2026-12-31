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
        ENVIRONMENT "TMPDIR=${work}/tmp;TOWER_FORMAT_COMPILER=$<TARGET_FILE:tower>;TOWER_FORMAT_LIBRARY=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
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
        "TOWER_C_COMPILER=$<TARGET_FILE:tower>" "TOWER_C_LIBRARY=${CMAKE_CURRENT_SOURCE_DIR}/scaffolding"
        "TOWER_C_CLANG=${TOWER_C_CLANG}" "TOWER_C_GCC=${TOWER_C_GCC}"
        "TOWER_C_CLANGXX=${TOWER_C_CLANGXX}" "TOWER_C_GXX=${TOWER_C_GXX}")
    endforeach()
  endif()
  tower_driver_file_selections("${guest}" "${driver-posix-capture_OBJECT}")
endfunction()

function(tower_driver_integrate)
  if(NOT TARGET tower)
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
    set(profile native_windows)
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
  target_sources(tower PRIVATE "${tower-driver_OBJECT}" "${tower-shader-emission_OBJECT}")
  # import dynamic: the runtime archive a program links for its dynamic imports.
  # A Linux arm64, Windows x64 or macOS arm64 cross build produces only this
  # archive for its target. Each platform links reloaded code with Tower's
  # linker for its format.
  if(triple MATCHES "^(x86_64|aarch64)-.*linux.*gnu|^x86_64-pc-windows-msvc|^(arm64|aarch64)-apple-" AND TARGET tower-backend-native)
    set(dynamic_platform linux-x64)
    set(dynamic_linker "${CMAKE_CURRENT_BINARY_DIR}/tower-backend-hosted-elf.o")
    if(triple MATCHES "apple")
      set(dynamic_platform macos-arm64)
      set(dynamic_linker "${CMAKE_CURRENT_BINARY_DIR}/tower-backend-macho.o")
      # The runtime's libSystem and LLVM-C imports, from the checked-in stubs,
      # and libLLVM.dylib from an LLVM 19 installation such as Homebrew llvm@19.
      set(dynamic_macos_files "")
      foreach(stub IN ITEMS libsystem llvm)
        set(definition "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/targets/dynamic_macos_${stub}.tbd")
        set(copy "${CMAKE_CURRENT_BINARY_DIR}/share/tower/dynamic-macos-arm64-${stub}.tbd")
        add_custom_command(OUTPUT "${copy}" COMMAND "${CMAKE_COMMAND}" -E copy "${definition}" "${copy}" DEPENDS "${definition}" VERBATIM)
        list(APPEND dynamic_macos_files "${copy}")
      endforeach()
      set(TOWER_MACOS_LLVM "" CACHE PATH "LLVM 19 installation with lib/libLLVM.dylib, such as Homebrew llvm@19")
      if(TOWER_MACOS_LLVM)
        set(copy "${CMAKE_CURRENT_BINARY_DIR}/share/tower/macos-arm64/libLLVM.dylib")
        add_custom_command(OUTPUT "${copy}" COMMAND "${CMAKE_COMMAND}" -E copy "${TOWER_MACOS_LLVM}/lib/libLLVM.dylib" "${copy}"
          DEPENDS "${TOWER_MACOS_LLVM}/lib/libLLVM.dylib" VERBATIM)
        list(APPEND dynamic_macos_files "${copy}")
      else()
        message(WARNING "Set TOWER_MACOS_LLVM to package libLLVM.dylib with the macOS dynamic import runtime")
      endif()
      add_custom_target(tower-dynamic-platform-files DEPENDS ${dynamic_macos_files})
    elseif(triple MATCHES "^aarch64")
      set(dynamic_platform linux-arm64)
    elseif(triple MATCHES "windows")
      set(dynamic_platform windows-x64)
      set(pe_input "${CMAKE_CURRENT_BINARY_DIR}/tower_backend_pe.tower")
      file(GENERATE OUTPUT "${pe_input}" CONTENT "import tower;\nimport backend.linker_tower_pe;\n")
      tower_runtime_object(tower-backend-pe "${pe_input}" "${triple}")
      set(dynamic_linker "${tower-backend-pe_OBJECT}")
      # The runtime's system imports, written from the checked-in definitions,
      # and LLVM-C.dll with its import library from an LLVM Windows release.
      find_program(TOWER_DLLTOOL NAMES llvm-dlltool llvm-dlltool-19 REQUIRED)
      set(TOWER_WINDOWS_LLVM "" CACHE PATH "LLVM Windows release with bin/LLVM-C.dll and lib/LLVM-C.lib")
      set(dynamic_windows_files "")
      foreach(dll IN ITEMS kernel32 ucrtbase)
        set(definition "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/targets/dynamic_windows_${dll}.def")
        set(import "${CMAKE_CURRENT_BINARY_DIR}/share/tower/dynamic-windows-x64-${dll}.lib")
        add_custom_command(OUTPUT "${import}" COMMAND "${TOWER_DLLTOOL}" -m i386:x86-64 -d "${definition}" -l "${import}"
          DEPENDS "${definition}" VERBATIM)
        list(APPEND dynamic_windows_files "${import}")
      endforeach()
      if(TOWER_WINDOWS_LLVM)
        foreach(item IN ITEMS bin/LLVM-C.dll lib/LLVM-C.lib)
          get_filename_component(name "${item}" NAME)
          set(copy "${CMAKE_CURRENT_BINARY_DIR}/share/tower/windows-x64/${name}")
          add_custom_command(OUTPUT "${copy}" COMMAND "${CMAKE_COMMAND}" -E copy "${TOWER_WINDOWS_LLVM}/${item}" "${copy}"
            DEPENDS "${TOWER_WINDOWS_LLVM}/${item}" VERBATIM)
          list(APPEND dynamic_windows_files "${copy}")
        endforeach()
      else()
        message(WARNING "Set TOWER_WINDOWS_LLVM to package LLVM-C.dll with the Windows dynamic import runtime")
      endif()
      add_custom_target(tower-dynamic-platform-files DEPENDS ${dynamic_windows_files})
    endif()
    string(REPLACE "-" "_" dynamic_unit "${dynamic_platform}")
    tower_runtime_object(dynamic-session "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/compiler/units/dynamic_${dynamic_unit}.tower" "${triple}" --imports temporal-frame-v1)
    tower_runtime_object(dynamic-temporal-frame "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/library/temporal_history.tower" "${triple}")
    get_property(dynamic_registry GLOBAL PROPERTY TOWER_TARGET_REGISTRY_RUNTIME)
    add_library(tower-dynamic-service STATIC "${dynamic-session_OBJECT}" "${dynamic-temporal-frame_OBJECT}"
      "${CMAKE_CURRENT_BINARY_DIR}/tower-compiler-host.o" "${CMAKE_CURRENT_BINARY_DIR}/tower_work_host.o"
      "${CMAKE_CURRENT_BINARY_DIR}/tower-backend-native.o" "${dynamic_linker}" "${dynamic_registry}")
    target_link_libraries(tower-dynamic-service PRIVATE tower-compiler-parser-nodes tower-compiler-semantics
      tower-compiler-entities tower-compiler-utilities tower-compiler-interpreter)
    set_target_properties(tower-dynamic-service PROPERTIES LINKER_LANGUAGE C PREFIX "" OUTPUT_NAME "dynamic-${dynamic_platform}"
      ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/share/tower")
    if(TARGET tower-dynamic-platform-files)
      add_dependencies(tower-dynamic-service tower-dynamic-platform-files)
    endif()
    add_dependencies(tower tower-dynamic-service)
  endif()
  if(NOT CMAKE_CROSSCOMPILING AND triple MATCHES "^x86_64-.*linux.*gnu" AND TARGET tower-backend-native)
    # The serial disk client has its own process entry and reuses the driver
    # diagnostics and platform services. Build only on explicit request.
    set(platform_input "${CMAKE_CURRENT_BINARY_DIR}/retained_unit_platform.tower")
    file(GENERATE OUTPUT "${platform_input}" CONTENT "${production_source}import host.driver_execution;\n")
    tower_runtime_object(retained-unit-platform "${platform_input}" "${triple}")
    tower_runtime_object(retained-unit-driver "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_units/driver.tower" "${triple}")
    add_executable(tower-retained-units EXCLUDE_FROM_ALL "${retained-unit-driver_OBJECT}" "${retained-unit-platform_OBJECT}")
    set_target_properties(tower-retained-units PROPERTIES LINKER_LANGUAGE CXX)
    get_target_property(client_libraries tower LINK_LIBRARIES)
    target_link_libraries(tower-retained-units PRIVATE ${client_libraries})
    # import dynamic: the package publication checks run in their own client,
    # which reuses the driver's platform services. The client supplies both
    # utility modules, so the link has exactly one provider of each symbol.
    set(package_libraries ${client_libraries})
    list(REMOVE_ITEM package_libraries tower-compiler-utilities)
    set(package_entry "${CMAKE_CURRENT_BINARY_DIR}/dynamic_package_checks.tower")
    file(GENERATE OUTPUT "${package_entry}" CONTENT "${production_source}import host.driver_execution;\nimport library.bytes;\nimport compiler.utf8;\nimport tests.dynamic_package_publication;\n")
    tower_runtime_object(dynamic-package-checks "${package_entry}" "${triple}")
    add_executable(tower-dynamic-package-checks EXCLUDE_FROM_ALL "${dynamic-package-checks_OBJECT}")
    set_target_properties(tower-dynamic-package-checks PROPERTIES LINKER_LANGUAGE CXX)
    target_link_libraries(tower-dynamic-package-checks PRIVATE ${package_libraries})
    # The macOS arm64 reload link, checked on Linux by a client that links a
    # stand-in module into a dylib and verifies the dylib's structure.
    set(macos_entry "${CMAKE_CURRENT_BINARY_DIR}/dynamic_macos_link.tower")
    file(GENERATE OUTPUT "${macos_entry}" CONTENT "${production_source}import host.driver_execution;\nimport library.bytes;\nimport compiler.utf8;\nimport tests.dynamic_macos_link;\n")
    tower_runtime_object(dynamic-macos-link "${macos_entry}" "${triple}")
    add_executable(tower-dynamic-macos-link EXCLUDE_FROM_ALL "${dynamic-macos-link_OBJECT}")
    set_target_properties(tower-dynamic-macos-link PROPERTIES LINKER_LANGUAGE CXX)
    target_link_libraries(tower-dynamic-macos-link PRIVATE ${package_libraries})
    if(TOWER_DRIVER_TESTS OR TOWER_EXECUTION_TESTS)
      set(macos_dir "${CMAKE_CURRENT_BINARY_DIR}/dynamic_macos")
      file(MAKE_DIRECTORY "${macos_dir}")
      add_test(NAME tower-dynamic-macos-link-build COMMAND "${CMAKE_COMMAND}" --build "${CMAKE_BINARY_DIR}" --target tower-dynamic-macos-link tower)
      add_test(NAME tower-dynamic-macos-module COMMAND "$<TARGET_FILE:tower>"
        "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/dynamic_macos_module.tower" --library --target arm64-apple-macos11 -o "${macos_dir}/module.o")
      set_tests_properties(tower-dynamic-macos-link-build tower-dynamic-macos-module PROPERTIES FIXTURES_SETUP dynamic-macos)
      add_test(NAME tower-dynamic-macos-link COMMAND "$<TARGET_FILE:tower-dynamic-macos-link>" "${macos_dir}/module.o" "${macos_dir}/module.dylib" dynamic_macos_score)
      set_tests_properties(tower-dynamic-macos-link PROPERTIES FIXTURES_REQUIRED dynamic-macos FIXTURES_SETUP dynamic-macos-dylib
        PASS_REGULAR_EXPRESSION "Tower macOS reload dylib checked")
      # LLVM's reader of the same dylib, independent of Tower's.
      find_program(TOWER_LLVM_OBJDUMP NAMES llvm-objdump-19 llvm-objdump HINTS "${LLVM_TOOLS_BINARY_DIR}")
      if(TOWER_LLVM_OBJDUMP)
        add_test(NAME tower-dynamic-macos-objdump COMMAND "${TOWER_LLVM_OBJDUMP}" --macho --dylib-id --exports-trie "${macos_dir}/module.dylib")
        set_tests_properties(tower-dynamic-macos-objdump PROPERTIES FIXTURES_REQUIRED dynamic-macos-dylib
          PASS_REGULAR_EXPRESSION "tower-dynamic.dylib[^_]*_dynamic_macos_score")
        set_tests_properties(tower-dynamic-macos-objdump PROPERTIES LABELS "native;focused;dynamic")
      endif()
      set_tests_properties(tower-dynamic-macos-link-build tower-dynamic-macos-module tower-dynamic-macos-link PROPERTIES LABELS "native;focused;dynamic")
      add_test(NAME tower-dynamic-package-build COMMAND "${CMAKE_COMMAND}" --build "${CMAKE_BINARY_DIR}" --target tower-dynamic-package-checks tower)
      set_tests_properties(tower-dynamic-package-build PROPERTIES FIXTURES_SETUP dynamic-package)
      add_test(NAME tower-dynamic-package-rollback COMMAND "$<TARGET_FILE:tower-dynamic-package-checks>" --package
        "$<TARGET_FILE:tower>" "${CMAKE_C_COMPILER}" "${CMAKE_SYSROOT}")
      set_tests_properties(tower-dynamic-package-rollback PROPERTIES FIXTURES_REQUIRED dynamic-package)
      # The editable example host scores each input line with its dynamic
      # modules; the static host imports the same modules as its control.
      set(example_root "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/examples/script_import")
      set(example_install "${CMAKE_CURRENT_BINARY_DIR}/dynamic_example")
      file(MAKE_DIRECTORY "${example_install}")
      add_test(NAME tower-dynamic-example-build COMMAND "$<TARGET_FILE:tower>" "${example_root}/host.tower"
        --cc "${CMAKE_C_COMPILER}" --sysroot "${CMAKE_SYSROOT}" -o "${example_install}/host")
      add_test(NAME tower-dynamic-example-static-build COMMAND "$<TARGET_FILE:tower>" "${example_root}/static_host.tower"
        --cc "${CMAKE_C_COMPILER}" --sysroot "${CMAKE_SYSROOT}" -o "${example_install}/static_host")
      set_tests_properties(tower-dynamic-example-build tower-dynamic-example-static-build PROPERTIES FIXTURES_SETUP dynamic-example)
      add_test(NAME tower-dynamic-example COMMAND sh -c "printf 'P0\\nQ0\\n' | ./host")
      add_test(NAME tower-dynamic-example-static COMMAND ./static_host)
      set_tests_properties(tower-dynamic-example PROPERTIES PASS_REGULAR_EXPRESSION "^42\n44\n$")
      set_tests_properties(tower-dynamic-example-static PROPERTIES PASS_REGULAR_EXPRESSION "^42\n$")
      set_tests_properties(tower-dynamic-example tower-dynamic-example-static PROPERTIES FIXTURES_REQUIRED dynamic-example
        WORKING_DIRECTORY "${example_install}" ENVIRONMENT "TOWER_DYNAMIC=quiet" TIMEOUT 60)
      set_tests_properties(tower-dynamic-package-build tower-dynamic-package-rollback tower-dynamic-example-build
        tower-dynamic-example-static-build tower-dynamic-example tower-dynamic-example-static PROPERTIES LABELS "native;focused;dynamic")
      # import dynamic: the driver runs the installed example, saves edits to its
      # rules.tower and checks the program's output and reports in each tier.
      set(dynamic_install "${CMAKE_CURRENT_BINARY_DIR}/dynamic_reload")
      file(MAKE_DIRECTORY "${dynamic_install}")
      add_test(NAME tower-dynamic-reload-build COMMAND "$<TARGET_FILE:tower>"
        "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/examples/dynamic_reload/main.tower"
        --cc "${CMAKE_C_COMPILER}" --sysroot "${CMAKE_SYSROOT}" -o "${dynamic_install}/dynamic_reload")
      add_test(NAME tower-dynamic-reload-driver-build COMMAND "$<TARGET_FILE:tower>"
        "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/dynamic_reload_driver.tower"
        --cc "${CMAKE_C_COMPILER}" --sysroot "${CMAKE_SYSROOT}" -o "${dynamic_install}/driver")
      set_tests_properties(tower-dynamic-reload-build tower-dynamic-reload-driver-build PROPERTIES FIXTURES_SETUP dynamic-reload)
      add_test(NAME tower-dynamic-reload COMMAND "${dynamic_install}/driver")
      add_test(NAME tower-dynamic-reload-fast COMMAND "${CMAKE_COMMAND}" -E env TOWER_DYNAMIC_TIER=fast "${dynamic_install}/driver")
      add_test(NAME tower-dynamic-reload-native COMMAND "${CMAKE_COMMAND}" -E env TOWER_DYNAMIC_TIER=native "${dynamic_install}/driver")
      add_test(NAME tower-dynamic-reload-poll COMMAND "${CMAKE_COMMAND}" -E env TOWER_DYNAMIC_WATCH=poll "${dynamic_install}/driver")
      add_test(NAME tower-dynamic-reload-off COMMAND "${CMAKE_COMMAND}" -E env TOWER_DYNAMIC=0 "${dynamic_install}/driver")
      set(dynamic_runs tower-dynamic-reload tower-dynamic-reload-fast tower-dynamic-reload-native tower-dynamic-reload-poll
        tower-dynamic-reload-off)
      set_tests_properties(${dynamic_runs} PROPERTIES FIXTURES_REQUIRED dynamic-reload
        WORKING_DIRECTORY "${dynamic_install}" ENVIRONMENT "PATH=${LLVM_TOOLS_BINARY_DIR}:$ENV{PATH}"
        RESOURCE_LOCK dynamic-reload TIMEOUT 60)
      set_tests_properties(tower-dynamic-reload-build tower-dynamic-reload-driver-build ${dynamic_runs} PROPERTIES LABELS "native;focused;dynamic")
      # Linux arm64 under QEMU. Supply the runtime archive from an aarch64 cross
      # build of tower-dynamic-service, a multiarch sysroot with its C runtime
      # and LLVM, and, without a binfmt registration, a path of at most 26
      # bytes to the sysroot's loader for the example's ELF interpreter field.
      set(TOWER_DYNAMIC_ARM64_ARCHIVE "" CACHE FILEPATH "dynamic-linux-arm64.a for the QEMU reload tests")
      set(TOWER_DYNAMIC_ARM64_SYSROOT "" CACHE PATH "Linux arm64 sysroot with libLLVM.so.19.1")
      set(TOWER_DYNAMIC_ARM64_INTERPRETER "" CACHE FILEPATH "Short path to the sysroot's ld-linux-aarch64.so.1")
      find_program(TOWER_DYNAMIC_QEMU NAMES qemu-aarch64)
      if(TOWER_DYNAMIC_ARM64_ARCHIVE AND TOWER_DYNAMIC_ARM64_SYSROOT AND TOWER_DYNAMIC_QEMU)
        configure_file("${TOWER_DYNAMIC_ARM64_ARCHIVE}" "${CMAKE_CURRENT_BINARY_DIR}/share/tower/dynamic-linux-arm64.a" COPYONLY)
        set(arm64_install "${CMAKE_CURRENT_BINARY_DIR}/dynamic_reload_arm64")
        file(MAKE_DIRECTORY "${arm64_install}")
        add_test(NAME tower-dynamic-reload-arm64-build COMMAND "$<TARGET_FILE:tower>"
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/examples/dynamic_reload/main.tower" --target aarch64-unknown-linux-gnu
          --cc "${CMAKE_C_COMPILER}" --sysroot "${TOWER_DYNAMIC_ARM64_SYSROOT}" -o "${arm64_install}/dynamic_reload")
        set_tests_properties(tower-dynamic-reload-arm64-build PROPERTIES FIXTURES_SETUP dynamic-reload-arm64)
        set(arm64_libraries "${TOWER_DYNAMIC_ARM64_SYSROOT}/lib/aarch64-linux-gnu:${TOWER_DYNAMIC_ARM64_SYSROOT}/usr/lib/aarch64-linux-gnu")
        set(arm64_environment "DYNAMIC_RELOAD_LAUNCHER=${TOWER_DYNAMIC_QEMU} -E LD_LIBRARY_PATH=${arm64_libraries}")
        if(TOWER_DYNAMIC_ARM64_INTERPRETER)
          list(APPEND arm64_environment "DYNAMIC_RELOAD_INTERPRETER=${TOWER_DYNAMIC_ARM64_INTERPRETER}")
        endif()
        add_test(NAME tower-dynamic-reload-arm64 COMMAND "${dynamic_install}/driver")
        add_test(NAME tower-dynamic-reload-arm64-fast COMMAND "${CMAKE_COMMAND}" -E env TOWER_DYNAMIC_TIER=fast "${dynamic_install}/driver")
        add_test(NAME tower-dynamic-reload-arm64-off COMMAND "${CMAKE_COMMAND}" -E env TOWER_DYNAMIC=0 "${dynamic_install}/driver")
        set(arm64_runs tower-dynamic-reload-arm64 tower-dynamic-reload-arm64-fast tower-dynamic-reload-arm64-off)
        set_tests_properties(${arm64_runs} PROPERTIES FIXTURES_REQUIRED "dynamic-reload;dynamic-reload-arm64"
          WORKING_DIRECTORY "${arm64_install}" ENVIRONMENT "${arm64_environment}" RESOURCE_LOCK dynamic-reload-arm64 TIMEOUT 180)
        set_tests_properties(tower-dynamic-reload-arm64-build ${arm64_runs} PROPERTIES LABELS "native;dynamic;qemu")
      endif()
      # Windows x64 under Wine, from a Windows cross build's share/tower.
      set(TOWER_DYNAMIC_WINDOWS "" CACHE PATH "share/tower of a Windows x64 cross build, for the Wine reload tests")
      find_program(TOWER_DYNAMIC_WINE NAMES wine64 PATHS /usr/lib/wine)
      if(TOWER_DYNAMIC_WINDOWS AND TOWER_DYNAMIC_WINE)
        foreach(file IN ITEMS dynamic-windows-x64.lib dynamic-windows-x64-kernel32.lib dynamic-windows-x64-ucrtbase.lib
            windows-x64/LLVM-C.lib windows-x64/LLVM-C.dll)
          configure_file("${TOWER_DYNAMIC_WINDOWS}/${file}" "${CMAKE_CURRENT_BINARY_DIR}/share/tower/${file}" COPYONLY)
        endforeach()
        set(windows_install "${CMAKE_CURRENT_BINARY_DIR}/dynamic_reload_windows")
        set(windows_prefix "WINEPREFIX=${CMAKE_CURRENT_BINARY_DIR}/wine-prefix" "WINEDEBUG=-all")
        file(MAKE_DIRECTORY "${windows_install}")
        add_test(NAME tower-dynamic-reload-windows-build COMMAND "$<TARGET_FILE:tower>"
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/examples/dynamic_reload/main.tower" --target x86_64-pc-windows-msvc
          --cc "${CMAKE_C_COMPILER}" -o "${windows_install}/dynamic_reload.exe")
        # Wine creates its prefix on first use; do that before any timed run.
        add_test(NAME tower-dynamic-reload-windows-prefix COMMAND "${TOWER_DYNAMIC_WINE}" wineboot --init)
        set_tests_properties(tower-dynamic-reload-windows-prefix PROPERTIES ENVIRONMENT "${windows_prefix}")
        set_tests_properties(tower-dynamic-reload-windows-build tower-dynamic-reload-windows-prefix PROPERTIES FIXTURES_SETUP dynamic-reload-windows)
        set(windows_environment "DYNAMIC_RELOAD_LAUNCHER=${TOWER_DYNAMIC_WINE}" "DYNAMIC_RELOAD_PROGRAM=dynamic_reload.exe" ${windows_prefix})
        add_test(NAME tower-dynamic-reload-windows COMMAND "${dynamic_install}/driver")
        add_test(NAME tower-dynamic-reload-windows-fast COMMAND "${CMAKE_COMMAND}" -E env TOWER_DYNAMIC_TIER=fast "${dynamic_install}/driver")
        add_test(NAME tower-dynamic-reload-windows-off COMMAND "${CMAKE_COMMAND}" -E env TOWER_DYNAMIC=0 "${dynamic_install}/driver")
        set(windows_runs tower-dynamic-reload-windows tower-dynamic-reload-windows-fast tower-dynamic-reload-windows-off)
        set_tests_properties(${windows_runs} PROPERTIES FIXTURES_REQUIRED "dynamic-reload;dynamic-reload-windows"
          WORKING_DIRECTORY "${windows_install}" ENVIRONMENT "${windows_environment}" RESOURCE_LOCK dynamic-reload-windows TIMEOUT 300)
        set_tests_properties(tower-dynamic-reload-windows-build tower-dynamic-reload-windows-prefix ${windows_runs}
          PROPERTIES LABELS "native;dynamic;wine")
      endif()
    endif()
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
      add_test(NAME tower-temporal-scalar-project COMMAND tower "${fixture}/project.tower"
        --jobs 1 -o "${work}/scalar-project")
      set_tests_properties(tower-temporal-scalar-project PROPERTIES FIXTURES_SETUP scalar_project)
      set(scalar_tests tower-temporal-scalar-project)
      foreach(step IN ITEMS recorder bulk-ordinary bulk-rejection ordinary-object ordinary-link ordinary
          tracked-object tracked-link tracked)
        set(test "tower-temporal-scalar-${step}")
        add_test(NAME ${test} COMMAND "${CMAKE_COMMAND}" -E env
          "TOWERC=$<TARGET_FILE:tower>" "CC=${CMAKE_C_COMPILER}" "TOWER_SCALAR_SOURCE=${fixture}"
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
        add_test(NAME ${test}-object COMMAND tower "${frame_fixture}/${guest}.tower"
          --library --jobs 1 --execution-profile "${frame_fixture}/execution.profile" ${site_outputs} -o "${work}/${frame}.o")
        set_tests_properties(${test}-object PROPERTIES FIXTURES_SETUP ${test}-object)
        add_test(NAME ${test}-link COMMAND tower "${frame_fixture}/${caller}.tower" --jobs 1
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
          add_test(NAME ${test}-${mode} COMMAND tower "${file_fixture}/guest.tower" --library
            --jobs 1 ${profile_args} -o "${file_work}/${mode}.o")
          set_tests_properties(${test}-${mode} PROPERTIES FIXTURES_SETUP ${test}-${mode})
          list(APPEND scalar_tests ${test}-${mode})
        endforeach()
        add_test(NAME ${test}-link COMMAND tower "${file_fixture}/checks.tower"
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
      add_test(NAME tower-temporal-body-snapshot-escape COMMAND tower
        "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_body_snapshot/escape.tower" --jobs 1
        --library --execution-profile "${frame_fixture}/execution.profile" -o "${work}/escape.o")
      set_tests_properties(tower-temporal-body-snapshot-escape PROPERTIES WILL_FAIL TRUE)
      list(APPEND scalar_tests tower-temporal-body-snapshot-escape)
      add_test(NAME tower-temporal-editor-loan-overlap COMMAND tower
        "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/temporal_editor_loan/overlap.tower" --jobs 1
        --library --execution-profile "${frame_fixture}/execution.profile" -o "${work}/overlap.o")
      set_tests_properties(tower-temporal-editor-loan-overlap PROPERTIES WILL_FAIL TRUE)
      list(APPEND scalar_tests tower-temporal-editor-loan-overlap)
      add_test(NAME tower-native-opcode-repair COMMAND "${CMAKE_COMMAND}" -E env
        "PATH=${LLVM_TOOLS_BINARY_DIR}:$ENV{PATH}" bash "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/native_opcodes/run.sh"
        "$<TARGET_FILE:tower>" "${CMAKE_CURRENT_BINARY_DIR}/native-opcode-check")
      list(APPEND scalar_tests tower-native-opcode-repair)
      add_test(NAME tower-native-generic-repair COMMAND "${CMAKE_COMMAND}" -E env
        "PATH=${LLVM_TOOLS_BINARY_DIR}:$ENV{PATH}" bash "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/native_generic/run.sh"
        "$<TARGET_FILE:tower>" "${CMAKE_CURRENT_BINARY_DIR}/native-generic-check")
      # About a hundred fixtures, each compiled twice: longer than the focused limit.
      set_tests_properties(tower-native-generic-repair PROPERTIES TIMEOUT 1800 LABELS "native;temporal")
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
    add_dependencies(tower-driver-tests tower)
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
    add_test(NAME tower-driver COMMAND tower-driver-tests "$<TARGET_FILE:tower>" "${runtime_bind}" ${runtime_test})
    set_tests_properties(tower-driver PROPERTIES WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-driver-checks")
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-async-checks")
    add_test(NAME tower-driver-async COMMAND tower-driver-tests --async "$<TARGET_FILE:tower>")
    set_tests_properties(tower-driver-async PROPERTIES LABELS "native;focused" WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-async-checks")
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-stronghold-checks")
    set(shelves "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/examples/proofs/stronghold_access")
    set(stronghold_split "")
    if(NOT CMAKE_CROSSCOMPILING AND triple MATCHES "^x86_64-((pc|unknown)-)?linux-gnu$")
      set(stronghold_split --copies-in-units)
    endif()
    add_test(NAME tower-driver-stronghold COMMAND tower-driver-tests --stronghold-profile
      "$<TARGET_FILE:tower>" "${shelves}/dependent.tower" "${shelves}/can_transfer.tower" ${stronghold_split})
    set_tests_properties(tower-driver-stronghold PROPERTIES LABELS "native;focused" WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-stronghold-checks")
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-stronghold-references")
    add_test(NAME tower-driver-stronghold-references COMMAND tower-driver-tests --stronghold-references "$<TARGET_FILE:tower>"
      "${shelves}/held.tower" "${shelves}/can_transfer.tower" ${stronghold_split})
    set_tests_properties(tower-driver-stronghold-references PROPERTIES LABELS "native;focused" WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-stronghold-references")
    if(stronghold_split)
      file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-stronghold-units")
      add_test(NAME tower-driver-stronghold-units COMMAND tower-driver-tests --stronghold-units "$<TARGET_FILE:tower>")
      set_tests_properties(tower-driver-stronghold-units PROPERTIES LABELS "native;focused" WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-stronghold-units")
    endif()
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-affected-checks")
    add_test(NAME tower-driver-affected COMMAND tower-driver-tests --affected-tests "$<TARGET_FILE:tower>")
    set_tests_properties(tower-driver-affected PROPERTIES WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-affected-checks")
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-library-storage-checks")
    add_test(NAME tower-driver-library-storage COMMAND tower-driver-tests --library-storage "$<TARGET_FILE:tower>")
    set_tests_properties(tower-driver-library-storage PROPERTIES LABELS "native;focused"
      WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-library-storage-checks")
    # library.simd128 kernels for wasm with simd128 (scaffolding/tests/simd_kernels.tower): no operation survives
    # as a call, constant shuffles are wasm's shuffle as in clang, saturating subtraction has LLVM 23's generic form,
    # a 64-bit lane load survives a record copy, and an interleave with zero is an extension.
    set(simd_ir "${CMAKE_CURRENT_BINARY_DIR}/simd-kernels.ll")
    add_test(NAME tower-driver-simd-kernels-ir COMMAND tower "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/simd_kernels.tower"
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
      add_test(NAME tower-driver-native-test-link COMMAND tower-driver-tests --native-test-link "$<TARGET_FILE:tower>" "${test_runtime}")
      set_tests_properties(tower-driver-native-test-link PROPERTIES WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-native-test-checks")
      if(TARGET tower-selected-test-count AND NOT CMAKE_CROSSCOMPILING AND triple MATCHES "^x86_64-((pc|unknown)-)?linux-gnu$")
        add_dependencies(tower-driver-tests tower-selected-test-count)
        set(options_owner "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/host/driver_options.tower")
        add_test(NAME tower-driver-float-options COMMAND tower-selected-test-count "1 test passed for ${options_owner}"
          "$<TARGET_FILE:tower>" --test "${options_owner}" --test-suffix _native_test.tower --test-details --jobs 1
          --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
        set_tests_properties(tower-driver-float-options PROPERTIES LABELS "native;focused")
        function(tower_driver_float_tests name suite count)
          set(entry "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/${suite}_test.tower")
          foreach(mode IN LISTS ARGN)
            add_test(NAME tower-driver-${name}-${mode} COMMAND tower-selected-test-count "${count} tests passed for ${entry}"
              "$<TARGET_FILE:tower>" --test "${entry}" --jobs 1 --test-details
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
          "$<TARGET_FILE:tower>" --test "${native_values}" --test-suffix _native_test.tower --jobs 1 --test-details
          --test-native-runtime "${test_runtime}" --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower")
        set_tests_properties(tower-driver-native-values-native PROPERTIES LABELS "native;focused")
        set(environment_test "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/f32_lowering_native_test.tower")
        add_test(NAME tower-driver-float-environment COMMAND tower-selected-test-count "1 test passed for ${environment_test}"
          "$<TARGET_FILE:tower>" --test "${environment_test}" --test-suffix _native_test.tower
          --numeric-semantics deterministic --jobs 1 --test-details --test-native-runtime "${test_runtime}" --link -lm)
        set_tests_properties(tower-driver-float-environment PROPERTIES LABELS "native;focused")
        # A reference helper produces the same answers. Check the ordinary object too.
        foreach(target IN ITEMS "${triple}" wasm32-unknown-unknown x86_64-pc-windows-msvc x86_64-w64-windows-gnu)
          set(comparison_object "${CMAKE_CURRENT_BINARY_DIR}/scalar-comparisons-${target}.o")
          set(check "tower-driver-scalar-comparisons-${target}")
          add_test(NAME "${check}-object" COMMAND tower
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
          add_test(NAME "${check}-object" COMMAND tower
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
          "$<TARGET_FILE:tower>" --test "${shift_test}" --jobs 1 --test-details --test-native-runtime "${test_runtime}")
        set(shift_ir "${CMAKE_CURRENT_BINARY_DIR}/dynamic-shift-words.ll")
        add_test(NAME tower-driver-dynamic-shift-ir COMMAND tower
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/dynamic_shift_words.tower" --library --jobs 1 --emit llvm-optimized -o "${shift_ir}")
        set_tests_properties(tower-driver-dynamic-shift-ir PROPERTIES FIXTURES_SETUP dynamic_shift LABELS "native;focused")
        add_test(NAME tower-driver-dynamic-shift-shape COMMAND "${CMAKE_COMMAND}" -E cat "${shift_ir}")
        set_tests_properties(tower-driver-dynamic-shift-shape PROPERTIES FIXTURES_REQUIRED dynamic_shift LABELS "native;focused"
          PASS_REGULAR_EXPRESSION "lshr i64" FAIL_REGULAR_EXPRESSION " phi |br label|br i1|sdiv ")
        # A signed shift by a constant is one arithmetic shift, not a biased unsigned division.
        set(signed_shift_test "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/signed_shift_constants_test.tower")
        add_test(NAME tower-driver-signed-shift-values COMMAND tower-selected-test-count "1 test passed for ${signed_shift_test}"
          "$<TARGET_FILE:tower>" --test "${signed_shift_test}" --jobs 1 --test-details --test-native-runtime "${test_runtime}")
        set_tests_properties(tower-driver-signed-shift-values PROPERTIES LABELS "native;focused")
        # The wasm32 arena's placements must match an independent first-fit model.
        tower_guest_runtime(native-test-libc "${triple}" posix ON UNINSTRUMENTED)
        get_property(guest_memory_runtime GLOBAL PROPERTY TOWER_GUEST_native-test-libc_OBJECT)
        add_dependencies(tower-driver-tests tower-guest-native-test-libc)
        set(guest_memory_test "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/guest_memory_model_test.tower")
        add_test(NAME tower-driver-guest-memory-model COMMAND tower-selected-test-count "1 test passed for ${guest_memory_test}"
          "$<TARGET_FILE:tower>" --test "${guest_memory_test}" --jobs 1 --test-details --test-native-runtime "${guest_memory_runtime}")
        set_tests_properties(tower-driver-guest-memory-model PROPERTIES LABELS "native;focused" TIMEOUT 90)
        set(signed_shift_ir "${CMAKE_CURRENT_BINARY_DIR}/signed-shift-constants.ll")
        add_test(NAME tower-driver-signed-shift-ir COMMAND tower
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/signed_shift_constants.tower" --library --target wasm32-unknown-unknown --jobs 1 --emit llvm-optimized -o "${signed_shift_ir}")
        set_tests_properties(tower-driver-signed-shift-ir PROPERTIES FIXTURES_SETUP signed_shift LABELS "native;focused")
        add_test(NAME tower-driver-signed-shift-shape COMMAND "${CMAKE_COMMAND}" -E cat "${signed_shift_ir}")
        set_tests_properties(tower-driver-signed-shift-shape PROPERTIES FIXTURES_REQUIRED signed_shift LABELS "native;focused"
          PASS_REGULAR_EXPRESSION "ashr i32 %[^,]+, 1\n" FAIL_REGULAR_EXPRESSION "udiv|lshr|xor i")
        # Under --address-semantics object, wasm without simd128 copies 9 to 16 constant bytes with two words at folded offsets.
        set(small_copies_ir "${CMAKE_CURRENT_BINARY_DIR}/small-copies.ll")
        add_test(NAME tower-driver-small-copies-ir COMMAND tower
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/small_copies.tower" --library --target wasm32-unknown-unknown --address-semantics object --jobs 1 --emit llvm-optimized -o "${small_copies_ir}")
        set_tests_properties(tower-driver-small-copies-ir PROPERTIES FIXTURES_SETUP small_copies LABELS "native;focused")
        add_test(NAME tower-driver-small-copies-shape COMMAND "${CMAKE_COMMAND}" -E cat "${small_copies_ir}")
        set_tests_properties(tower-driver-small-copies-shape PROPERTIES FIXTURES_REQUIRED small_copies LABELS "native;focused"
          PASS_REGULAR_EXPRESSION "getelementptr inbounds i8, ptr %[^,]+, i32 8\n" FAIL_REGULAR_EXPRESSION "llvm[.]mem(move|cpy)")
        # A width hint would let LLVM reassociate the float sum; the scaling loop keeps it.
        set(reduction_ir "${CMAKE_CURRENT_BINARY_DIR}/float-reduction-order.ll")
        add_test(NAME tower-driver-float-reduction-ir COMMAND tower
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/float_reduction_order.tower" --library --target "${triple}" --jobs 1 --emit llvm-optimized -o "${reduction_ir}")
        set_tests_properties(tower-driver-float-reduction-ir PROPERTIES FIXTURES_SETUP float_reduction LABELS "native;focused")
        add_test(NAME tower-driver-float-reduction-shape COMMAND "${CMAKE_COMMAND}" -E cat "${reduction_ir}")
        set_tests_properties(tower-driver-float-reduction-shape PROPERTIES FIXTURES_REQUIRED float_reduction LABELS "native;focused"
          PASS_REGULAR_EXPRESSION "fmul <8 x float>" FAIL_REGULAR_EXPRESSION "vector[.]reduce[.]fadd|fadd <")
        # External C callers can link the four hardware conversions without a Tower runtime.
        set(width_object "${CMAKE_CURRENT_BINARY_DIR}/tower-float-width.o")
        add_test(NAME tower-driver-float-width-object COMMAND tower
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/float_width_conversion.tower"
          --library --target "${triple}" --jobs 1 -o "${width_object}")
        set_tests_properties(tower-driver-float-width-object PROPERTIES FIXTURES_SETUP float_width_object LABELS "native;focused")
        add_test(NAME tower-driver-float-width-external-link COMMAND "${CMAKE_C_COMPILER}"
          -shared -Wl,-z,defs "${width_object}" -o "${CMAKE_CURRENT_BINARY_DIR}/libtower-float-width.so")
        set_tests_properties(tower-driver-float-width-external-link PROPERTIES FIXTURES_REQUIRED float_width_object LABELS "native;focused")
        set(wasm_width_object "${CMAKE_CURRENT_BINARY_DIR}/tower-wasm-float-width.o")
        add_test(NAME tower-driver-wasm-float-width-object COMMAND tower
          "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/float_width_conversion.tower"
          --library --target wasm32-unknown-unknown --jobs 1 -o "${wasm_width_object}")
        set_tests_properties(tower-driver-wasm-float-width-object PROPERTIES FIXTURES_SETUP wasm_width LABELS "native;focused")
        add_test(NAME tower-driver-wasm-float-width-symbols COMMAND "${LLVM_TOOLS_BINARY_DIR}/llvm-nm" -u "${wasm_width_object}")
        set_tests_properties(tower-driver-wasm-float-width-symbols PROPERTIES FIXTURES_REQUIRED wasm_width LABELS "native;focused"
          FAIL_REGULAR_EXPRESSION "tower_strict_float_convert")
      endif()
    endif()
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-codegen-policy-checks")
    add_test(NAME tower-driver-codegen-policies COMMAND tower-driver-tests --codegen-policies "$<TARGET_FILE:tower>")
    set_tests_properties(tower-driver-codegen-policies PROPERTIES LABELS "native;focused"
      WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-codegen-policy-checks")
    file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-module-path-checks")
    add_test(NAME tower-driver-module-paths COMMAND tower-driver-tests --module-paths
      "$<TARGET_FILE:tower>" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
    set_tests_properties(tower-driver-module-paths PROPERTIES
      WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-module-path-checks")
    set(format_work "${CMAKE_CURRENT_BINARY_DIR}/tower-format-driver-checks")
    file(MAKE_DIRECTORY "${format_work}/tmp")
    add_test(NAME tower-driver-formatting COMMAND tower-driver-tests --formatting
      "$<TARGET_FILE:tower>" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
    set_tests_properties(tower-driver-formatting PROPERTIES
      WORKING_DIRECTORY "${format_work}" ENVIRONMENT "TMPDIR=${format_work}/tmp")
    if(platform STREQUAL "posix")
      file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-work-view-checks")
      add_test(NAME tower-work-view-invalid-dispose COMMAND tower-driver-tests --work-view-invalid-dispose
        "$<TARGET_FILE:tower>" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/work_view_invalid_dispose.tower")
      set_tests_properties(tower-work-view-invalid-dispose PROPERTIES
        WORKING_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-work-view-checks")
    endif()
    foreach(check IN ITEMS native package)
      file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/tower-${check}-differential-checks")
      add_test(NAME tower-driver-${check}-differential COMMAND tower-driver-tests --${check}-differential
        "$<TARGET_FILE:tower>" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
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
          "$<TARGET_FILE:tower>" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding"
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
