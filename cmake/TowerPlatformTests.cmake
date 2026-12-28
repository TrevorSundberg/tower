# Checks of the platform modules with the backends of Linux: program start and
# frames, files, child processes, file requests, the window with its input, and
# sound. Those backends need no display and no sound device, and the checks write
# only below their working directory. They are one program, so that the library
# compiles once. Each name is a test of its own. What nothing here can run is only
# compiled. docs/ci/platform-checks.md says what runs elsewhere.
function(tower_platform_tests root work)
  file(MAKE_DIRECTORY "${work}")
  add_test(NAME tower-platform-compile COMMAND towerc "${root}/scaffolding/tests/platform/linux_programs.tower" --jobs 2
    --foundation "${root}/scaffolding/foundation.tower" --providers "${root}/scaffolding/host/targets.tower"
    --cc "${CMAKE_C_COMPILER}" --emit exe -o "${work}/linux_programs")
  set_tests_properties(tower-platform-compile PROPERTIES FIXTURES_SETUP tower-platform PROCESSORS 2
    LABELS "native;focused;platform" TIMEOUT 120)
  add_test(NAME tower-platform-program COMMAND "${work}/linux_programs" program first "two words")
  add_test(NAME tower-platform-requests COMMAND "${work}/linux_programs" requests first)
  add_test(NAME tower-platform-requests-again COMMAND "${work}/linux_programs" requests second)
  add_test(NAME tower-platform-closing-again COMMAND "${work}/linux_programs" closing)
  set(checks tower-platform-program tower-platform-requests tower-platform-requests-again tower-platform-closing-again)
  foreach(name IN ITEMS files process window closing audio audio-policy audio-stress program-alert screen)
    add_test(NAME "tower-platform-${name}" COMMAND "${work}/linux_programs" "${name}")
    list(APPEND checks "tower-platform-${name}")
  endforeach()
  set_tests_properties(${checks} PROPERTIES FIXTURES_REQUIRED tower-platform WORKING_DIRECTORY "${work}"
    LABELS "native;focused;platform" TIMEOUT 120)
  # The second run must find what the first one stored.
  set_tests_properties(tower-platform-requests-again PROPERTIES DEPENDS tower-platform-requests)
  set_tests_properties(tower-platform-closing-again PROPERTIES DEPENDS tower-platform-closing)
  # The backends of Windows with the programs that need a GPU, a person or Windows, and
  # those of a Mac, which has none of its own yet.
  add_test(NAME tower-platform-compiles-windows COMMAND towerc "${root}/scaffolding/tests/platform/windows_programs.tower"
    --jobs 2 --target x86_64-w64-windows-gnu --foundation "${root}/scaffolding/foundation.tower"
    --providers "${root}/scaffolding/host/targets.tower" --emit foundation -o "${work}/windows_programs.txt")
  add_test(NAME tower-platform-compiles-mac COMMAND towerc "${root}/scaffolding/tests/closing_conformance.tower"
    --jobs 2 --target arm64-apple-macos11 --foundation "${root}/scaffolding/foundation.tower"
    --providers "${root}/scaffolding/host/targets.tower" --emit foundation -o "${work}/mac_program.txt")
  set_tests_properties(tower-platform-compiles-windows tower-platform-compiles-mac PROPERTIES PROCESSORS 2
    LABELS "native;focused;platform" TIMEOUT 120)
endfunction()
