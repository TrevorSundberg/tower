# Checks of the platform modules: program start and frames, files, child processes, file
# requests, the window with its input, and sound. They need no display and no sound device.
# They are one program, so that the library compiles once. Each name is a test of its own in
# a folder of its own, see tests/platform/own_copy.tower. What nothing here can run is only
# compiled. docs/ci/platform-checks.md says what runs elsewhere.
function(tower_platform_tests root work)
  file(MAKE_DIRECTORY "${work}")
  add_test(NAME tower-platform-compile COMMAND tower "${root}/scaffolding/tests/platform/programs.tower" --jobs 2
    --foundation "${root}/scaffolding/foundation.tower" --providers "${root}/scaffolding/tests/platform/scripted_targets.tower"
    --cc "${CMAKE_C_COMPILER}" --emit exe -o "${work}/programs")
  set_tests_properties(tower-platform-compile PROPERTIES FIXTURES_SETUP tower-platform PROCESSORS 2
    LABELS "native;focused;platform" TIMEOUT 120)
  foreach(name IN ITEMS program files process requests window closing audio audio-policy audio-stress program-alert screen wide-products)
    file(MAKE_DIRECTORY "${work}/${name}")
    add_test(NAME "tower-platform-${name}" COMMAND "${work}/programs" alone "${work}/programs" "${name}")
    set_tests_properties("tower-platform-${name}" PROPERTIES FIXTURES_REQUIRED tower-platform WORKING_DIRECTORY "${work}/${name}"
      LABELS "native;focused;platform" TIMEOUT 120)
  endforeach()
  # The loader finds no driver then.
  set_tests_properties(tower-platform-screen PROPERTIES ENVIRONMENT "VK_DRIVER_FILES=none.json;VK_ICD_FILENAMES=none.json")
  # The backends of Windows with the programs that need a person, and those of a Mac, which
  # has none of its own yet.
  add_test(NAME tower-platform-compiles-windows COMMAND tower "${root}/scaffolding/tests/platform/windows_programs.tower"
    --jobs 2 --target x86_64-w64-windows-gnu --foundation "${root}/scaffolding/foundation.tower"
    --providers "${root}/scaffolding/host/targets.tower" --emit foundation -o "${work}/windows_programs.txt")
  add_test(NAME tower-platform-compiles-mac COMMAND tower "${root}/scaffolding/tests/closing_conformance.tower"
    --jobs 2 --target arm64-apple-macos11 --foundation "${root}/scaffolding/foundation.tower"
    --providers "${root}/scaffolding/host/targets.tower" --emit foundation -o "${work}/mac_program.txt")
  set_tests_properties(tower-platform-compiles-windows tower-platform-compiles-mac PROPERTIES PROCESSORS 2
    LABELS "native;focused;platform" TIMEOUT 120)
endfunction()
