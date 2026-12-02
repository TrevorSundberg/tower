# Linux-hosted Windows x64 application. Keep package_<scene> available for
# stage-only checks, including explicit source overrides.
set(link_sources "${CMAKE_CURRENT_LIST_DIR}")
set(MINGW_ROOT "/usr/x86_64-w64-mingw32" CACHE PATH "Windows x64 import library root")
set(app_flags --target "${APP_TARGET}" --jobs 1 --foundation "${sources}/foundation.tower")
set(guest "${sample}/webgpu/perspective/main.tower")
set(runtime "${sources}/../bootstrap/linux-x64/share/tower/runtime-windows-x64.ll")
file(MAKE_DIRECTORY "${dir}")

add_custom_command(OUTPUT "${dir}/guest.obj"
  COMMAND "${TOWERC}" "${guest}" ${app_flags} --emit object -o "${dir}/guest.obj" --depfile "${dir}/guest.obj.d"
  DEPENDS "${TOWERC}" "${guest}" DEPFILE "${dir}/guest.obj.d" VERBATIM)
add_custom_command(OUTPUT "${dir}/draw.obj"
  COMMAND x86_64-w64-mingw32-objcopy --redefine-sym gpu_render_pipeline=perspective_pipeline guest.obj draw.obj
  DEPENDS "${dir}/guest.obj" WORKING_DIRECTORY "${dir}" VERBATIM)
add_custom_command(OUTPUT "${dir}/pipeline.obj"
  COMMAND "${TOWERC}" "${link_sources}/pipeline.tower" ${app_flags} --library
    -o "${dir}/pipeline.obj" --depfile "${dir}/pipeline.obj.d"
  DEPENDS "${TOWERC}" "${link_sources}/pipeline.tower" DEPFILE "${dir}/pipeline.obj.d" VERBATIM)
add_custom_command(OUTPUT "${dir}/runtime.obj"
  COMMAND clang-19 "--target=${APP_TARGET}" -O2 -ffreestanding -fno-builtin -mllvm -disable-loop-idiom-all
    -c "${runtime}" -o "${dir}/runtime.obj"
  DEPENDS "${runtime}" VERBATIM)
add_custom_command(OUTPUT "${dir}/stages.obj"
  COMMAND clang-19 "--target=${APP_TARGET}" -c "${link_sources}/stages.S" -o stages.obj
  DEPENDS "${link_sources}/stages.S" "${dir}/vertex.dxil" "${dir}/fragment.dxil"
  WORKING_DIRECTORY "${dir}" VERBATIM)

set(verifier "${CMAKE_CURRENT_BINARY_DIR}/verify_linked_dxil")
add_custom_command(OUTPUT "${verifier}"
  COMMAND "${TOWERC}" "${link_sources}/verify.tower" --jobs 1 --target x86_64-pc-linux-gnu
    --foundation "${sources}/foundation.tower" --sysroot "${APP_SYSROOT}" -o "${verifier}" --depfile "${verifier}.d"
  DEPENDS "${TOWERC}" "${link_sources}/verify.tower" DEPFILE "${verifier}.d" VERBATIM)

# MSVC-target Tower objects use the same KernelBase stack probe as the Tower PE linker.
set(probe "${dir}/kernelbase.a")
add_custom_command(OUTPUT "${probe}"
  COMMAND x86_64-w64-mingw32-dlltool -m i386:x86-64 -d "${link_sources}/kernelbase.def" --deterministic-libraries -t probe -l kernelbase.a
  DEPENDS "${link_sources}/kernelbase.def" WORKING_DIRECTORY "${dir}" VERBATIM)
set(imports "${probe}")
set(objects "${dir}/draw.obj" "${dir}/pipeline.obj" "${dir}/runtime.obj" "${dir}/stages.obj")
foreach(lib d3d12 dxgi version kernel32 ucrtbase)
  list(APPEND imports "${MINGW_ROOT}/lib/lib${lib}.a")
endforeach()
set(pe "${dir}/perspective.linked.exe")
add_custom_command(OUTPUT "${pe}"
  COMMAND x86_64-w64-mingw32-ld --no-insert-timestamp --subsystem console --entry mainCRTStartup
    --dependency-file "${pe}.d" -Map "${pe}.map" -o "${pe}" ${objects} ${imports}
  COMMAND "${CMAKE_COMMAND}" "-Dpe=${pe}" "-Druntime=${runtime}" -P "${link_sources}/link_inputs.cmake"
  DEPENDS ${objects} ${imports} "${runtime}" "${link_sources}/link_inputs.cmake"
  DEPFILE "${pe}.d" VERBATIM)
set(verified "${dir}/perspective.exe")
add_custom_command(OUTPUT "${verified}"
  COMMAND x86_64-w64-mingw32-objcopy --dump-section .towerVS=linked.vertex --dump-section .towerPS=linked.fragment "${pe}" extracted.tmp
  COMMAND "${CMAKE_COMMAND}" -E rm -f extracted.tmp
  COMMAND "${verifier}"
  COMMAND "${CMAKE_COMMAND}" -E copy "${pe}" "${verified}"
  DEPENDS "${pe}" "${verifier}" ${receipts} WORKING_DIRECTORY "${dir}" VERBATIM)
add_custom_target(perspective_application ALL DEPENDS "${verified}")
install(PROGRAMS "${verified}" DESTINATION "${package}/bin")
