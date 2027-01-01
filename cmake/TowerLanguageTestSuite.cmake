# The optional kit owns a private compiler/resource tree. Its test sources
# and providers never enter the ordinary native or browser compiler packages.
get_property(scc_runtime GLOBAL PROPERTY TOWER_GUEST_native-test_OBJECT)
get_property(scc_allocator GLOBAL PROPERTY TOWER_RUNTIME_INSTRUMENTED_OBJECT)
set(scc_providers "${scc_runtime}" "${scc_allocator}" "${CMAKE_CURRENT_BINARY_DIR}/tower-compiler-bytes.o"
  "${CMAKE_CURRENT_BINARY_DIR}/tower-compiler-utf8.o" "$<TARGET_FILE:tower-compiler-memory>")
tower_selected_test_count("${triple}")
add_custom_target(tower-entity-tests ALL DEPENDS tower tower-selected-test-count tower-guest-native-test
  "${scc_allocator}" tower-compiler-memory)
add_custom_target(tower-language-tests DEPENDS tower-entity-tests ${scc_providers})
if(narrow_abi_tests)
  # The native test guest uses the same ELF profile as its uninstrumented runtime.
  tower_runtime_object(narrow-foreign-library
    "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/narrow_foreign_library.tower" "${triple}" UNINSTRUMENTED)
  add_custom_target(tower-narrow-foreign-provider DEPENDS "${narrow-foreign-library_OBJECT}")
  add_custom_target(tower-narrow-foreign-tests ALL DEPENDS
    tower-narrow-foreign-provider tower tower-selected-test-count tower-guest-native-test)
  add_dependencies(tower-language-tests tower-narrow-foreign-tests)
  list(APPEND scc_providers "${narrow-foreign-library_OBJECT}")
endif()
set(frontend_owner_tests OFF)
if(TOWER_DRIVER_TESTS AND NOT CMAKE_CROSSCOMPILING AND NOT TOWER_SANITIZER AND triple MATCHES "^x86_64-.*linux.*gnu")
  set(frontend_owner_tests ON)
  tower_runtime_object(compiler-work-owner-provider
    "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding/tests/compiler_work_owner_provider.tower" "${triple}")
  get_target_property(owner_transport tower-compiler-work-serial INTERFACE_SOURCES)
  add_custom_target(tower-frontend-owner-providers ALL DEPENDS "${compiler-work-owner-provider_OBJECT}" "${owner_transport}")
  add_dependencies(tower-language-tests tower-frontend-owner-providers)
  list(APPEND scc_providers "${compiler-work-owner-provider_OBJECT}" "${owner_transport}")
endif()
add_custom_target(tower-scc-suite DEPENDS tower-language-tests)
# Retain the original component and prefix for consumers of the SCC installation.
# CTest reads the same registrations in the build and after relocation.
set(scc_bin "${CMAKE_CURRENT_BINARY_DIR}")
set(scc_objects "${CMAKE_CURRENT_BINARY_DIR}")
set(scc_root "${CMAKE_CURRENT_SOURCE_DIR}/scaffolding")
configure_file("${CMAKE_CURRENT_LIST_DIR}/TowerLanguageTests.cmake.in" "scc-tests.cmake" @ONLY)
set_property(DIRECTORY APPEND PROPERTY TEST_INCLUDE_FILES "${CMAKE_CURRENT_BINARY_DIR}/scc-tests.cmake")

set(scc_bin ".")
set(scc_objects "${scc_bin}/providers")
set(scc_root "${scc_bin}/share/tower")
configure_file("${CMAKE_CURRENT_LIST_DIR}/TowerLanguageTests.cmake.in" "scc-install/CTestTestfile.cmake" @ONLY)
set(scc_install COMPONENT SccTests EXCLUDE_FROM_ALL)
install(PROGRAMS "$<TARGET_FILE:tower>" "$<TARGET_FILE:tower-selected-test-count>" DESTINATION scc-suite ${scc_install})
install(FILES bootstrap/linux-x64/LLVM-LICENSE.txt "${CMAKE_CURRENT_BINARY_DIR}/scc-install/CTestTestfile.cmake" DESTINATION scc-suite ${scc_install})
install(FILES ${scc_providers} DESTINATION scc-suite/providers ${scc_install})
foreach(resource IN LISTS builtin_modules)
  get_filename_component(dir "${resource}" DIRECTORY)
  install(FILES "${CMAKE_CURRENT_BINARY_DIR}/share/tower/${resource}" DESTINATION "scc-suite/share/tower/${dir}" ${scc_install})
endforeach()
get_property(scc_runtimes GLOBAL PROPERTY TOWER_GUEST_NATIVE_RESOURCES)
install(FILES ${scc_runtimes} DESTINATION scc-suite/share/tower ${scc_install})
get_property(scc_targets GLOBAL PROPERTY TOWER_GUEST_NATIVE_TARGETS)
install(FILES ${scc_targets} DESTINATION scc-suite/share/tower/targets ${scc_install})
install(FILES scaffolding/library/bytes_test.tower scaffolding/library/graph_components_test.tower scaffolding/library/graph_components_wrong.tower
  scaffolding/library/graph_components_expectations.tower scaffolding/library/sha256_test.tower scaffolding/library/float_bits_test.tower
  scaffolding/library/simd128_test.tower scaffolding/library/sse2_test.tower
  scaffolding/library/integer_bits_width_test.tower
  scaffolding/library/flexbox.tower scaffolding/library/flexbox_test.tower
  scaffolding/library/float_text_test.tower scaffolding/library/temporal_region_test.tower
  scaffolding/library/test_data.tower scaffolding/library/work_graph_test.tower scaffolding/library/work_budget_test.tower
  scaffolding/library/work_graph_cases.tower scaffolding/library/work_graph_random_test.tower
  scaffolding/library/entity_stage_ownership_test.tower
  scaffolding/library/stack_test.tower scaffolding/library/queue_test.tower
  scaffolding/library/arithmetic_test.tower scaffolding/library/ar_archive_test.tower scaffolding/library/base64_test.tower scaffolding/library/decimal_text_test.tower scaffolding/library/hex_text_test.tower
  scaffolding/library/libc_test.tower scaffolding/library/range_test.tower
  scaffolding/library/crc32_test.tower scaffolding/library/zip_archive_crc_test.tower
  scaffolding/library/archive_cases.tower scaffolding/library/archive_keep_test.tower
  scaffolding/library/tar_read_test.tower scaffolding/library/tar_write_test.tower scaffolding/library/zip_read_test.tower
  scaffolding/library/byte_stream_cases.tower scaffolding/library/gzip_decode_test.tower
  scaffolding/library/xz_decode_test.tower scaffolding/library/zstd_decode_test.tower
  scaffolding/library/gzip_test.tower scaffolding/library/gzip_test_data.tower
  scaffolding/library/audio_mixer_test.tower scaffolding/library/clock_test.tower scaffolding/library/test_waiting.tower
  scaffolding/library/file_requests_test.tower scaffolding/library/input_events_test.tower
  scaffolding/library/input_feed_test.tower scaffolding/library/input_state_test.tower
  scaffolding/library/key_codes_test.tower scaffolding/library/program_loop_test.tower
  scaffolding/library/sound_bank_test.tower scaffolding/library/stream_feeder_test.tower scaffolding/library/temporal_stdin_test.tower
  scaffolding/library/window_test.tower scaffolding/library/race_report_test.tower
  DESTINATION scc-suite/share/tower/library ${scc_install})
install(FILES
  scaffolding/library/adler32_test.tower scaffolding/library/base85_test.tower scaffolding/library/bit_reader_test.tower
  scaffolding/library/block_texture_test.tower scaffolding/library/byte_spans_test.tower scaffolding/library/fixed_decimal_test.tower scaffolding/library/number_scan_test.tower
  scaffolding/library/big_endian_test.tower scaffolding/library/c_integers_test.tower scaffolding/library/swar_test.tower
  scaffolding/library/unaligned_test.tower scaffolding/library/atan2f_test.tower scaffolding/library/exp2f_test.tower
  scaffolding/library/fmod_test.tower scaffolding/library/log2f_test.tower scaffolding/library/bit_writer_test.tower
  scaffolding/library/fft_test.tower scaffolding/library/deflate_best_test.tower scaffolding/library/huffman_test.tower
  scaffolding/library/lzma_decode_test.tower scaffolding/library/lzma_encode_test.tower
  scaffolding/library/color_text_test.tower scaffolding/library/easing_test.tower scaffolding/library/exponential_test.tower
  scaffolding/library/float_decimal_test.tower scaffolding/library/float_math_test.tower scaffolding/library/grid_line_test.tower
  scaffolding/library/image_test.tower scaffolding/library/inflate_test.tower scaffolding/library/job_lists_test.tower
  scaffolding/library/jobs_test.tower scaffolding/library/json_cases.tower scaffolding/library/json_map_cases.tower
  scaffolding/library/json_map_test.tower scaffolding/library/json_syntax_test.tower scaffolding/library/json_test.tower
  scaffolding/library/lzx_test.tower scaffolding/library/mdct_test.tower scaffolding/library/ogg_test.tower
  scaffolding/library/overlap_shapes_test.tower scaffolding/library/overlap_world_test.tower scaffolding/library/png_test.tower
  scaffolding/library/random_test.tower scaffolding/library/resample_test.tower
  scaffolding/library/slice_test.tower scaffolding/library/stable_sort_test.tower
  scaffolding/library/javascript_package_test.tower scaffolding/library/browser_output_test.tower
  scaffolding/library/text_builder_test.tower scaffolding/library/text_map_test.tower scaffolding/library/trigonometry_test.tower scaffolding/library/utf8_test.tower
  scaffolding/library/vorbis_test.tower scaffolding/library/xxhash_test.tower scaffolding/library/zlib_test.tower
  DESTINATION scc-suite/share/tower/library ${scc_install})
install(FILES
  scaffolding/library/graphics/texture_atlas_test.tower
  DESTINATION scc-suite/share/tower/library/graphics ${scc_install})
install(FILES
  scaffolding/tests/library_suites/formats_suite.tower scaffolding/tests/library_suites/values_suite.tower
  scaffolding/tests/library_suites/json_suite.tower scaffolding/tests/library_suites/jobs_suite.tower
  scaffolding/tests/library_suites/scene_suite.tower scaffolding/tests/library_suites/media_suite.tower
  DESTINATION scc-suite/share/tower/tests/library_suites ${scc_install})
install(FILES
  scaffolding/library/angle_test.tower scaffolding/library/bounds_test.tower scaffolding/library/quaternion_test.tower
  scaffolding/library/ray_test.tower scaffolding/library/transform_test.tower scaffolding/library/value_noise_test.tower
  scaffolding/library/vector_math_test.tower
  DESTINATION scc-suite/share/tower/library ${scc_install})
install(FILES
  scaffolding/library/graphics/bitmap_font_test.tower scaffolding/library/graphics/camera_test.tower
  scaffolding/library/graphics/camera_controls_test.tower scaffolding/library/graphics/color_test.tower
  scaffolding/library/graphics/frustum_test.tower scaffolding/library/graphics/matrix4_test.tower
  scaffolding/library/graphics/mesh_shapes_test.tower scaffolding/library/graphics/line_shader_test.tower
  scaffolding/library/graphics/sprite_list_test.tower scaffolding/library/graphics/sprite_raster_test.tower
  scaffolding/library/graphics/sprite_shader_test.tower
  DESTINATION scc-suite/share/tower/library/graphics ${scc_install})
install(FILES scaffolding/host/jobs_portable.tower scaffolding/host/jobs_memory.tower scaffolding/host/work_portable.tower
  scaffolding/host/work_callbacks_portable.tower scaffolding/host/work_ticket_portable.tower
  DESTINATION scc-suite/share/tower/host ${scc_install})
install(DIRECTORY scaffolding/library/flexbox DESTINATION scc-suite/share/tower/library ${scc_install})
install(FILES scaffolding/library/graphics/gpu_screen_test.tower scaffolding/library/graphics/upload_ring_test.tower
  DESTINATION scc-suite/share/tower/library/graphics ${scc_install})
# program_page prints what host/page_bindings.tower holds, so it is no module of the compiler.
install(FILES scaffolding/library/program_page.tower scaffolding/library/program_page_test.tower DESTINATION scc-suite/share/tower/library ${scc_install})
install(FILES scaffolding/host/clock_scripted.tower scaffolding/host/page_bindings.tower DESTINATION scc-suite/share/tower/host ${scc_install})
install(FILES scaffolding/tests/library_suites/platform_suite.tower DESTINATION scc-suite/share/tower/tests/library_suites ${scc_install})
install(FILES scaffolding/tests/flexbox/layout_suite.tower scaffolding/tests/flexbox/component_suite.tower
  scaffolding/tests/flexbox/sizing_suite.tower scaffolding/tests/flexbox/style_suite.tower
  scaffolding/tests/flexbox/children_test.tower
  scaffolding/tests/flexbox/grid_test.tower scaffolding/tests/flexbox/grid_witness_test.tower
  scaffolding/tests/flexbox/lane_test.tower
  scaffolding/tests/flexbox/distribution_test.tower scaffolding/tests/flexbox/events_test.tower
  scaffolding/tests/flexbox/jvm_getters_test.tower scaffolding/tests/flexbox/model_test.tower
  DESTINATION scc-suite/share/tower/tests/flexbox ${scc_install})
install(FILES scaffolding/host/memory.tower scaffolding/host/memory_libc.tower scaffolding/host/memory_types.tower
  scaffolding/host/work_linux.tower scaffolding/host/work_dispatch.tower scaffolding/host/atomics_portable.tower
  DESTINATION scc-suite/share/tower/host ${scc_install})
install(FILES scaffolding/compiler/generic_registry.tower scaffolding/compiler/generic_registry_types.tower
  scaffolding/compiler/entity_require.tower DESTINATION scc-suite/share/tower/compiler ${scc_install})
install(FILES scaffolding/tests/entities.tower scaffolding/tests/entities_test.tower scaffolding/tests/entities.expected
  scaffolding/tests/entity_views.tower scaffolding/tests/entity_views_test.tower scaffolding/tests/entity_views.expected
  scaffolding/tests/generic_registry.tower scaffolding/tests/generic_registry_test.tower scaffolding/tests/generic_registry.expected
  scaffolding/tests/generic_body_budget.tower scaffolding/tests/entity_store.tower scaffolding/tests/entity_store_test.tower
  scaffolding/tests/entity_store_cases_test.tower
  scaffolding/tests/compiler_buffer_contract.tower scaffolding/tests/compiler_buffer_contract_test.tower
  scaffolding/tests/work_arena_shared_fixture.tower scaffolding/tests/work_arena_shared_fixture_test.tower
  scaffolding/tests/work_arena_fault_fixture.tower scaffolding/tests/work_arena_fault_fixture_test.tower
  scaffolding/tests/entity_stage_ownership_cases.tower scaffolding/tests/entity_storage_finalizer.tower
  scaffolding/tests/decimal_round_trips.tower scaffolding/tests/decimal_round_trips_test.tower
  scaffolding/tests/graph_components_checks_test.tower scaffolding/tests/print_values.tower scaffolding/tests/utility_checks.tower
  scaffolding/tests/narrow_foreign.tower scaffolding/tests/narrow_foreign_test.tower
  DESTINATION scc-suite/share/tower/tests ${scc_install})
if(frontend_owner_tests)
  install(FILES scaffolding/tests/compiler_buffer_owner.tower scaffolding/tests/compiler_buffer_owner_test.tower
    scaffolding/tests/compiler_work_owner.tower scaffolding/tests/compiler_work_owner_test.tower
    DESTINATION scc-suite/share/tower/tests ${scc_install})
endif()
install(FILES scaffolding/compiler/semantic_statements_cfg_output.tower
  DESTINATION scc-suite/share/tower/compiler ${scc_install})
install(FILES scaffolding/tests/semantic_statements_cfg_inputs/exchange.tower
  scaffolding/tests/semantic_statements_cfg_inputs/exchange_test.tower
  scaffolding/tests/semantic_statements_cfg_inputs/exchange.expected
  DESTINATION scc-suite/share/tower/tests/semantic_statements_cfg_inputs ${scc_install})
