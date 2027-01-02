# IDE service integration, currently linked into the WASI host. All policies,
# ownership and functional fixtures are Tower; no native adapter is generated.
option(TOWER_IDE_TESTS "Include focused Tower IDE service fixtures" OFF)
option(TOWER_IDE_PACKAGE_TESTS "Include Tower package ownership fixtures" OFF)
function(tower_ide_integrate target)
  set(object tower-compiler-ide)
  set(source "import tower;\n")
  foreach(module IN ITEMS state selftest parser tree completion execution artifacts candidate script_image)
    string(APPEND source "import host.ide_${module};\n")
  endforeach()
  if(TOWER_IDE_TESTS)
    string(APPEND object "-tests")
    string(APPEND source "import tests.ide;\n")
  endif()
  if(TOWER_IDE_PACKAGE_TESTS)
    string(APPEND object "-package")
    string(APPEND source "import tests.ide_package_checks;\n")
  endif()
  # The IDE checks and the shipped reactor share a build directory. Keep
  # each import set's generated input, object and depfile together so that
  # switching targets only relinks the previously built variants.
  string(REPLACE "-" "_" stem "${object}")
  set(input "${CMAKE_CURRENT_BINARY_DIR}/${stem}.tower")
  file(GENERATE OUTPUT "${input}" CONTENT "${source}")
  tower_runtime_object(${object} "${input}" wasm32-unknown-unknown)
  target_sources(${target} PRIVATE "${${object}_OBJECT}")
  # Tower foreign imports use env; this is the same existing host call contract.
  target_link_options(${target} PRIVATE "-Wl,--undefined=tw_foreign_call" "-Wl,--allow-undefined-file=${CMAKE_CURRENT_SOURCE_DIR}/cmake/IdeImports.txt")
  set_property(TARGET ${target} APPEND PROPERTY LINK_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/cmake/IdeImports.txt")
  # A module with its own checks exports all of its functions, because more of them are called there.
  if(NOT TOWER_IDE_TESTS AND NOT TOWER_IDE_PACKAGE_TESTS)
    tower_page_exports(${target})
  endif()
endfunction()
# What pages and tests call.
function(tower_page_exports target)
  set(list "${CMAKE_CURRENT_SOURCE_DIR}/playground/exports.txt")
  target_link_options(${target} PRIVATE "-Wl,--only-named-exports" "-Wl,--export-if-defined-list=${list}")
  set_property(TARGET ${target} APPEND PROPERTY LINK_DEPENDS "${list}")
endfunction()
