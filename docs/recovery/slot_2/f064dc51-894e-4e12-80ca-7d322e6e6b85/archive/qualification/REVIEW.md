# Host 2 generated-draw checkout qualification

Review branch rendering/public-vulkan-generated-draw, tip b1667731b770401c23ef00189f58302ba7d65b30. Implementation 47b59fb80f68274b5874b8277b1d397a6b26f75a, immediate ancestor a8ad7de0608421ae3f1d671dbdd524cadef95468. Journal section “Public checkout build of the Vulkan generated-draw window”. Local merge-tree against 4cf76750ea6c1d1cc8a5d2ea47153cb5c0849663 was clean. Review and release from the manager's normal checkout. The accompanying incremental Git bundle requires a8ad7de0.

## Public build and live check

From the repository root, supply the installed Linux tools and libraries recorded in identities.txt. For this host, host-env.sh selected public packages installed in the build directory and the existing authenticated X11 session. No display credentials are included. Debian package URLs and index SHA-256 values appear in package-uris.txt and validation-package.txt. Debian packages were downloaded over HTTPS and verified against those hashes before dpkg-deb extraction. The SDL source was https://libsdl.org/release/SDL3-3.2.24.tar.gz (sdl-source.sha256). The build used CMake Release/Ninja with SDL_X11=ON, SDL_WAYLAND=OFF, SDL_TEST_LIBRARY=OFF, SDL_X11_XSCRNSAVER=OFF, the local X development prefix on CMAKE_PREFIX_PATH and C_INCLUDE_PATH, four Ninja jobs and cmake --install. The initial Xrender header failure and the completed resumed build are separate logs.

```sh
TOWER_NATIVE_BUILD="$PWD/build/cmake-native" TOWER_BUILD_JOBS=4 bash playground/scripts/build-native.sh
source build/qualification/host-env.sh
d=scaffolding/examples/vulkan_generated_draw
"$d/build" build/generated-draw
build/generated-draw/run --adapter 0
"$d/check_usage" build/generated-draw
```

build.log, run.log and usage.log include stdout, stderr and GNU time's status. measure.sh ran the no-argument launcher on one and four CPU affinities. Every measured output matched capture/frames.bin. The file includes all guarded GPU packets and all rendered rows. The CPU files and three validated modules are in capture/. From a built output directory, ./check regenerates the RGBA oracles and verifies frames.bin. The expected final checker output is checked_frame=11, packet_count=3, matching_pixels=149723. GPU, driver and module identities are printed in run.log. The separate WSI fixture needs no display. TOWERC=build/cmake-native/towerc with output directory 'build/override draw' passed build, check_usage and run; missing compiler/runtime controls exited 1.

The layer run added VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation, VK_LAYER_PATH pointing to the installed explicit_layer.d, VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT and VK_LOADER_DEBUG=layer. Layer injection and checked frames appear in sync-validation.log. Sanitizers were run with sanitizers.sh. LeakSanitizer exited 1 after presenting all 12 frames (11168 bytes). ASan without leak checking verified the capture. TSan exited 66 before a confirmed frame. Tower source-level UBSan is unsupported. No physical monitor scanout or hardware Wayland claim.

For the separate 2x2 control the following commands used the public target runtime object and Khronos validation installed as above.

```sh
v=scaffolding/library/graphics/vulkan
build/native/towerc "$v/readback_fixture.tower" --library --jobs 1 --foundation "$PWD/scaffolding/foundation.tower" -o build/probe/rgba8.o
cc -Wl,--gc-sections build/probe/rgba8.o build/generated-draw/runtime.o -l:libvulkan.so.1 -latomic -o build/probe/rgba8
build/probe/rgba8 0
```

assignment-base.sh and current-main.sh record the independent source exports and compiler builds. On current main the clean native build log is current-main-first-native.log; the initial patch overlay failed to apply inside the nested source export. The corrected overlay reused that native build. Compiler, runtime, all modules and frame identities are at the end of each successful log.

## Archive compatibility

Only archive-replay.log and optional-browser.log require the prior packet (assignment 49add9d8). With P pointing to its extraction, export KIT="$P/kit", VULKAN_LOADER="$P/linux/lib/libvulkan.so.1" and prepend "$P/linux/lib" to LD_LIBRARY_PATH. Run the example build and check_usage with build/archive-draw, then build/archive-draw/run --adapter 0. The resulting frames.bin matched the complete ordinary capture. Separately, (cd build/generated-draw && ./check "$P/inputs/webgpu") passed all eight retained browser captures and the native capture. No browser rerun is claimed.

SHA256SUMS covers the uncompressed evidence members. Verify the tar.gz and bundle against the accompanying SHA-256 receipt, then extract and run sha256sum -c SHA256SUMS in qualification/.
