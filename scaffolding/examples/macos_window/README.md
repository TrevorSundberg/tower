# Tower shader window on macOS

This universal development app targets macOS 12 or later and draws a full-screen
triangle with color bands in a resizable window. Native Mac execution is pending. It needs a
Metal device on which MoltenVK exposes Vulkan 1.3 dynamic rendering and
presentation to an RGBA8 or BGRA8 UNORM swapchain. The archive includes SDL
3.2.24, Vulkan Loader 1.4.363, MoltenVK 1.4.2 and their notices. Both slices
search `@executable_path/../Frameworks`. The app-local ICD manifest under
`Contents/Resources/vulkan/icd.d` selects the bundled MoltenVK library.

## Launch

Extract `Tower-Shader-Window-macOS-universal.tar.gz` and double-click
**Tower Vulkan Window** in Finder. Close the window to quit. Option+Return
(Alt+Enter) toggles fullscreen and restores the previous window size. For a
bounded run from Terminal, start in the archive's directory and run

```sh
tar -xzf Tower-Shader-Window-macOS-universal.tar.gz
app="$PWD/Tower Vulkan Window.app"
bin="$app/Contents/MacOS/TowerVulkanWindow"
cd /
VK_LOADER_SEARCH_ONLY_IN_BUNDLE=1 "$bin" --frames 120
```

To use the bundled per-draw color shader from the same directory outside the
app, run

```sh
"$bin" --push-colors 2643169 5941784
```

The region to the right of the diagonal alternates between orange and green
every 90 presented frames. The two decimal values encode R, G and B in the
low three bytes of a four-byte fragment push constant. The other two regions
keep their shader-defined colors. Press V to toggle the existing VSync
selection or Option+Return to toggle fullscreen. Use `--frames 180` to bound
a two-color run. Explicit `--shaders` and `--fragment` paths resolve from the
caller's working directory. With explicit stages, use `--push-colors` only for
a fragment expecting this four-byte range at offset zero.

The 120-frame command prints both SPIR-V hashes, `first frame presented` and
`presented_frames=120`. The executable finds the stages through SDL's bundle
Resources path. The usual `--undecorated`, `--desktop`, `--adapter`,
`--present-mode` and `--exclusive W H HZ_NUM HZ_DEN` options are available.
The development signature is ad hoc. Gatekeeper may request local approval.
[Apple's guidance for downloaded apps](https://support.apple.com/en-us/102445)

## Edit and rebuild

The app includes the exact `triangle.tower`, `color.tower` and `color_regions_push.tower` that produced
its stage binaries in `Contents/Resources`. Make a working copy outside the
sealed app. Set `KIT` to the extracted b9c95e4b `Tower shader demo/linux` directory on
x86-64 Linux. Compile and validate the edited stages, then copy the vertex
and selected fragment to the Mac.

```sh
"$KIT/towerc" triangle.tower --target vulkan1.1 --shader-stage vertex --entry vertex -o triangle.spv
"$KIT/towerc" color.tower --target vulkan1.1 --shader-stage fragment --entry pixel -o color.spv
"$KIT/towerc" color_regions_push.tower --target vulkan1.1 --shader-stage fragment --entry pixel -o color_regions_push.spv
"$KIT/bin/spirv-val" --target-env vulkan1.1 color_regions_push.spv
"$KIT/bin/spirv-val" --target-env vulkan1.1 triangle.spv
"$KIT/bin/spirv-val" --target-env vulkan1.1 color.spv
```

In the Mac directory containing the rebuilt stages, run

```sh
"$bin" --shaders triangle.spv "$(stat -f %z triangle.spv)" "$(shasum -a 256 <triangle.spv | cut -d' ' -f1)" \
                  color.spv "$(stat -f %z color.spv)" "$(shasum -a 256 <color.spv | cut -d' ' -f1)" --frames 120
```

For a double-clickable build of an edit, put the edited Tower files in the
source checkout's `scaffolding/examples/shader_fragment/`, then run the Linux
packager below. It regenerates all three modules, embeds their new byte counts
and SHA-256 identities in the native entry, and seals the app.

## Cross-build

Use the b9c95e4b `Tower shader demo/linux` compiler directory, its parent
demo directory, or the 8b288e80 standalone Linux shader kit. These compilers
support the three-parameter fragment entry. Install LLVM 19.1.7 including
ld64.lld, Ninja, GNU coreutils/tar, flock, and rcodesign 0.29.0 on Linux x64.
Use the b47ee68a inputs from SDL's macOS universal framework and LunarG SDK
1.4.363.1, including the SDK's sibling vkcube.app driver manifest, offline
notices and the Zig 0.14.1 libSystem text stub. The evidence packet includes
the tool and input identities, commands, and a rebuild script. Run in the
source checkout with absolute input paths

```sh
scaffolding/examples/macos_window/package.sh "$PWD/build/mac-window" \
  "$SDL3_FRAMEWORK" "$VULKAN_SDK_MACOS" "$LIBSYSTEM_TBD" "$NOTICES" "$KIT"
```

The kit supplies the ordinary compiler, compiler resources, assembler,
validator and both matching Darwin runtime modules. The source checkout
supplies the window and its imports. Each slice retains the executable and
object depfiles. The universal app preserves the original vendor binaries and
the SDL framework symlinks.

## Native smoke checklist

Repeat the checks on Apple silicon and Intel. The build receipt covers Linux
cross-compilation. Native presentation, Apple signature verification, Developer
ID signing and notarization are open.

1. Record `sw_vers`, `uname -m`, GPU and display details from
   `system_profiler SPDisplaysDataType`, display scaling and refresh. Run
   `codesign --verify --deep --strict --verbose=2 "$app"`, `lipo -archs "$bin"`
   and `otool -L "$bin"`. Keep the commands, exits and diagnostics.
2. Double-click from Finder and confirm the bands fill the client. Run the
   terminal command from `/`. Record selected Vulkan device, driver, UUID,
   format, physical swapchain extent, mode and 120 presentations. Capture
   the presented client area at native pixel resolution. Compare its
   unscaled RGB crop to the CPU oracle for that physical extent. The packet
   has factory references at 720×450 and 511×293. Record display color
   transforms if the compositor capture differs.
   Launch the bundled push mode for at least 180 frames. Check the printed
   fragment digest against `419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70`.
   Sample both phases. For x > y expect RGB (225,84,40) then (24,170,90),
   for x < y (20,100,180), and on the diagonal (255,255,224).
3. Drag a corner to resize the window. On Retina compare logical points and
   drawable pixels, including a move between displays of differing scale if
   available. Record extents and check the color bands after each transition.
4. Record floating geometry and monitor. Plain Return should preserve them.
   Hold Option+Return past key repeat, release, and press again. Verify one
   transition per press and restoration of geometry, monitor and decoration.
   Repeat from `--undecorated` and `--desktop`.
5. Minimize, restore, resize and quit. Check that presentation resumes without
   a stale or blank frame. With a supported exclusive timing verify the actual
   display and refresh on entry and restoration on exit. Try
   `--exclusive 1 1 60000 1001 --frames 1` and retain exit 1 plus the
   unavailable-timing diagnostic. Check the desktop timing afterwards.

[Window and presentation contract](../tower_vulkan_window.md)
