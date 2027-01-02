# Platform artifacts assembled entirely by Tower, using upstream LLVM APIs for
# explicit startup / foreign-data ABI connections. These are target outputs.
function(tower_guest_runtime name triple profile entry)
  if(ARGN AND NOT ARGN STREQUAL "UNINSTRUMENTED")
    message(FATAL_ERROR "Unknown guest runtime build policy: ${ARGN}")
  endif()
  if(TARGET tower-guest-${name})
    return()
  endif()
  tower_runtime_tools()
  get_property(bind GLOBAL PROPERTY TOWER_RUNTIME_BIND)
  set(base "${CMAKE_CURRENT_BINARY_DIR}/guest-${name}")
  string(REPLACE "-" "_" source_name "guest_${name}")
  set(input "${CMAKE_CURRENT_BINARY_DIR}/${source_name}.tower")
  set(source "import tower;\n")
  set(modules guest_runtime)
  set(trap_entry guest_runtime_trap)
  set(main_entry guest_runtime_main)
  if(name STREQUAL "native-test" OR name STREQUAL "native-test-libc" OR name STREQUAL "execution-test")
    set(trap_entry guest_native_test_trap)
    set(main_entry guest_native_test_main)
    list(APPEND modules guest_native_test native_test_linux)
  endif()
  set(pairs guest_runtime_allocate tower_allocate guest_runtime_reallocate tower_reallocate guest_runtime_deallocate tower_deallocate)
  if(name STREQUAL "native-test" OR name STREQUAL "execution-test")
    # The caller links the allocator and its observation functions as one supply.
    set(pairs)
  endif()
  list(APPEND pairs guest_runtime_float_binary tower_strict_float_binary
    guest_runtime_float_convert tower_strict_float_convert
    guest_runtime_float_from_integer tower_strict_float_from_integer
    guest_runtime_float_to_integer tower_strict_float_to_integer
    guest_runtime_float_print tower_strict_float_print
    --declare guest_runtime_output tower_print)
  if(profile STREQUAL "windows")
    list(APPEND modules guest_windows guest_bytes)
  elseif(NOT profile MATCHES "^linux-" AND NOT profile MATCHES "^(wasm|wasip1)$")
    list(APPEND modules guest_libc)
  endif()
  if(profile MATCHES "^linux-")
    string(REPLACE "-" "_" profile_module "${profile}")
    list(APPEND modules guest_linux guest_${profile_module} guest_bytes)
  elseif(profile MATCHES "^(wasm|wasip1)$")
    list(APPEND modules guest_bytes guest_wasm_runtime wide_product)
    list(APPEND pairs --weak __multi3)
    list(APPEND pairs guest_host_allocate malloc guest_host_reallocate realloc guest_host_free free)
    if(profile STREQUAL "wasip1")
      list(APPEND modules guest_wasi)
      list(APPEND pairs --platform wasip1)
    else()
      list(APPEND pairs --platform wasm32)
    endif()
  elseif(profile STREQUAL "posix")
    list(APPEND modules guest_posix)
    if(name STREQUAL "execution-test")
      # The accompanying temporal_stdin_test supplies platform_read.
      list(APPEND pairs platform_read guest_posix_read)
    endif()
  endif()
  if(NOT profile STREQUAL "wasm")
    list(APPEND modules guest_output)
    list(APPEND pairs guest_runtime_print tower_print ${trap_entry} tower_trap)
  endif()
  if(NOT profile STREQUAL "posix")
    list(APPEND pairs guest_runtime_copy memcpy guest_runtime_move memmove guest_runtime_fill memset)
  endif()
  if(entry)
    list(APPEND modules guest_entry)
    list(APPEND pairs --declare guest_program_main tower_main)
    if(profile STREQUAL "windows")
      list(APPEND pairs guest_runtime_start mainCRTStartup)
    elseif(profile MATCHES "^linux-")
      list(APPEND pairs guest_runtime_start tower_start)
    elseif(profile STREQUAL "posix")
      list(APPEND pairs ${main_entry} main)
    elseif(profile STREQUAL "wasip1")
      list(APPEND pairs guest_wasi_start _start)
    endif()
  endif()
  if(profile MATCHES "^linux-")
    list(APPEND pairs --platform "${profile}")
  endif()
  list(APPEND pairs --exports private)
  foreach(module IN LISTS modules)
    string(APPEND source "import host.${module};\n")
  endforeach()
  file(GENERATE OUTPUT "${input}" CONTENT "${source}")
  add_custom_command(OUTPUT "${base}-unbound.ll" "${base}.ll"
    COMMAND "${TOWER_BOOTSTRAP_COMPILER}" "${input}" --jobs "${TOWER_COMPILER_JOBS}" --library --target "${triple}"
      --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
      --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower"
      --emit llvm -o "${base}-unbound.ll" --depfile "${base}.d"
    COMMAND "${bind}" "${base}-unbound.ll" "${base}.ll" ${pairs}
    DEPFILE "${base}.d"
    DEPENDS "${input}" "${bind}" tower-runtime-bind "${TOWER_BOOTSTRAP_COMPILER}" VERBATIM)
  if(TOWER_SANITIZER AND NOT ARGN)
    tower_sanitizer_object(guest-${name} "${base}.ll" "${triple}" "${input}"
      -ffreestanding -fno-builtin -fno-stack-protector -mllvm -disable-loop-idiom-all)
  else()
    add_custom_command(OUTPUT "${base}.o"
      COMMAND "${TOWER_RUNTIME_HOST_CC}" --target=${triple} -O2 -ffreestanding -fno-builtin
        -fno-stack-protector -mllvm -disable-loop-idiom-all -c "${base}.ll" -o "${base}.o"
      DEPENDS "${base}.ll" "${TOWER_RUNTIME_HOST_CC}" VERBATIM)
  endif()
  set_source_files_properties("${base}.o" PROPERTIES GENERATED TRUE EXTERNAL_OBJECT TRUE)
  add_custom_target(tower-guest-${name} DEPENDS "${base}.o")
  set_property(GLOBAL PROPERTY TOWER_GUEST_${name}_OBJECT "${base}.o")
  set_property(GLOBAL PROPERTY TOWER_GUEST_${name}_IR "${base}.ll")
endfunction()

function(tower_selected_test_count triple)
  if(TARGET tower-selected-test-count)
    return()
  endif()
  get_property(guest_library GLOBAL PROPERTY TOWER_GUEST_host-library_OBJECT)
  tower_runtime_object(tower-selected-test-count "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/selected_test_count.tower" "${triple}")
  add_executable(tower-selected-test-count ${tower-selected-test-count_OBJECT} "${guest_library}")
  set_target_properties(tower-selected-test-count PROPERTIES LINKER_LANGUAGE C)
endfunction()

function(tower_native_test_selection suite unit summary widths)
  set(entry "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/${unit}.tower")
  foreach(jobs IN LISTS widths)
    set(name "tower-${suite}-jobs-${jobs}")
    add_test(NAME "${name}" COMMAND tower-selected-test-count "${summary} passed for ${entry}"
      "${TOWER_BOOTSTRAP_COMPILER}" --test "${entry}" --jobs "${jobs}" --test-details
      ${ARGN})
    set_tests_properties("${name}" PROPERTIES LABELS "native;focused" TIMEOUT 60)
  endforeach()
endfunction()

function(tower_native_test_selections suite unit owner_summary direct_summary)
  tower_native_test_selection("${suite}-owner" "${unit}" "${owner_summary}" "1;4" ${ARGN})
  tower_native_test_selection("${suite}-direct" "${unit}_test" "${direct_summary}" "1;4" ${ARGN})
endfunction()

function(tower_guest_native_resources triple)
  if(CMAKE_SYSTEM_NAME STREQUAL "Linux" AND triple MATCHES "linux.*gnu")
    tower_guest_runtime(native-test "${triple}" posix ON UNINSTRUMENTED)
  endif()
  if(triple MATCHES "windows")
    set(profile windows)
  else()
    set(profile posix)
  endif()
  tower_guest_runtime(host-library "${triple}" "${profile}" OFF UNINSTRUMENTED)
  foreach(spec IN ITEMS
      "wasm32|wasm32-unknown-unknown|wasm"
      "wasip1|wasm32-unknown-wasi|wasip1"
      "linux-x64|x86_64-unknown-linux-gnu|linux-x64"
      "linux-arm64|aarch64-unknown-linux-gnu|linux-arm64"
      "host-linux-x64|x86_64-unknown-linux-gnu|posix"
      "host-linux-arm64|aarch64-unknown-linux-gnu|posix"
      "windows-x64|x86_64-pc-windows-msvc|windows"
      "windows-arm64|aarch64-pc-windows-msvc|windows"
      "macos-x64|x86_64-apple-macos11|posix"
      "macos-arm64|arm64-apple-macos11|posix")
    string(REPLACE "|" ";" fields "${spec}")
    list(GET fields 0 name)
    list(GET fields 1 target)
    list(GET fields 2 platform)
    set(entry ON)
    if(platform STREQUAL "wasm")
      set(entry OFF)
    endif()
    # Distributed guest programs are target resources, not compiler/test objects.
    tower_guest_runtime("${name}" "${target}" "${platform}" "${entry}" UNINSTRUMENTED)
    get_property(ir GLOBAL PROPERTY TOWER_GUEST_${name}_IR)
    set(resource "${CMAKE_CURRENT_BINARY_DIR}/share/tower/runtime-${name}.ll")
    set_property(GLOBAL APPEND PROPERTY TOWER_GUEST_NATIVE_RESOURCES "${resource}")
    add_custom_command(OUTPUT "${resource}"
      COMMAND "${CMAKE_COMMAND}" -E copy_if_different "${ir}" "${resource}"
      DEPENDS "${ir}" VERBATIM)
    # The compiler links this object into programs. tools/guest_resource_plan.tower has its name too.
    get_property(object GLOBAL PROPERTY TOWER_GUEST_${name}_OBJECT)
    string(REGEX MATCH "^host-" hosted "${name}")
    set(object_resource "${CMAKE_CURRENT_BINARY_DIR}/share/tower/targets/${target}-${hosted}runtime.o")
    set_property(GLOBAL APPEND PROPERTY TOWER_GUEST_NATIVE_TARGETS "${object_resource}")
    add_custom_command(OUTPUT "${object_resource}"
      COMMAND "${CMAKE_COMMAND}" -E copy_if_different "${object}" "${object_resource}"
      DEPENDS "${object}" VERBATIM)
    add_custom_target(tower-runtime-resource-${name} DEPENDS "${resource}" "${object_resource}")
    add_dependencies(tower tower-runtime-resource-${name})
  endforeach()

  # Bind the Tower resource plan to the bootstrap host's target compiler.
  execute_process(COMMAND "${CMAKE_COMMAND}" -E env TOWER_PROCESS_UNITS=1 "${builtin_host}"
    OUTPUT_FILE "${builtin_inventory}.process" COMMAND_ERROR_IS_FATAL ANY)
  file(STRINGS "${builtin_inventory}.process" process_units)
  foreach(names IN ITEMS libSystem.tbd glibc_x86_64.txt glibc_aarch64.txt)
    configure_file(scaffolding/targets/${names} share/tower/targets/${names} COPYONLY)
  endforeach()
  foreach(spec IN LISTS process_units)
    string(REPLACE "|" ";" fields "${spec}")
    list(GET fields 0 object)
    list(GET fields 1 target)
    list(GET fields 2 source)
    get_filename_component(source_name "${source}" NAME_WE)
    add_custom_command(OUTPUT "${object}"
      COMMAND "${TOWER_BOOTSTRAP_COMPILER}" "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/${source}"
        --library --emit object --jobs 1 --target "${target}"
        --bedrock "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/bedrock.tower"
        --foundation "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/foundation.tower"
        -o "${object}" --depfile "process-${target}-${source_name}.d"
      DEPFILE "process-${target}-${source_name}.d" DEPENDS "scaffolding/${source}" "${TOWER_BOOTSTRAP_COMPILER}" VERBATIM)
    list(APPEND process_objects "${object}")
  endforeach()
  set(definitions "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/targets")
  set(archives share/tower/targets/bytes.lib share/tower/targets/ucrtbase.lib share/tower/targets/kernel32.lib share/tower/targets/kernelbase.lib)
  add_custom_command(OUTPUT ${archives}
    COMMAND "${CMAKE_COMMAND}" -E env "TOWER_PROCESS_ARCHIVES=${definitions}" "${builtin_host}"
    DEPENDS "${definitions}/ucrtbase_exports.def" "${definitions}/kernel32_exports.def" "${definitions}/kernelbase_exports.def"
      "${builtin_host}" bytes.obj VERBATIM)
  add_custom_target(tower-process-resources DEPENDS ${process_objects} ${archives})
  add_dependencies(tower tower-process-resources)
endfunction()
