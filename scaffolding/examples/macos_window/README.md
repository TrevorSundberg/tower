# Tower Vulkan Window on macOS

The universal app contains the same Tower sample used for Linux presentation at
commit `415fb1c616225da5449bf7ff455daf90cde26fe5`. It draws a white castle on
an alternating background. It targets Apple silicon and Intel Macs running
macOS 12 or later with a Metal-capable GPU that supplies the sample's Vulkan
1.3 dynamic rendering and presentation features. The app includes SDL3, the
Vulkan loader and MoltenVK. [Sample and options](../tower_vulkan_window.md) ·
[MoltenVK requirements](https://github.com/KhronosGroup/MoltenVK/blob/v1.4.2/Docs/MoltenVK_Runtime_UserGuide.md#build-and-runtime-requirements)

## Launch

Extract the app archive on the Mac and double-click **Tower Vulkan Window** in
Finder. The following Terminal commands open it from the extracted directory.
The second invocation writes the adapter, effective window timing, swapchain
pixel dimensions, present mode and completed frame count to the terminal.

```sh
tar -xzf Tower-Vulkan-Window-macOS-universal.tar.gz
open "./Tower Vulkan Window.app"
# Close the first window, then run a bounded check.
"./Tower Vulkan Window.app/Contents/MacOS/TowerVulkanWindow" --frames 120
```

A successful bounded run prints `first frame presented` and
`presented_frames=120`. These are acceptance criteria for a Mac receiver.
The host-12 build was cross-checked on Linux. The app has an ad-hoc signature.
Developer ID signing and Apple notarization remain open for public distribution.
macOS may ask for local approval of a downloaded development build. [Apple's
Gatekeeper guidance](https://support.apple.com/en-us/102445)

## Verify on a Mac desktop

```sh
app="./Tower Vulkan Window.app"
bin="$app/Contents/MacOS/TowerVulkanWindow"
codesign --verify --deep --strict --verbose=2 "$app"
lipo -archs "$bin"
otool -L "$bin"
VK_LOADER_SEARCH_ONLY_IN_BUNDLE=1 "$bin" --frames 120
"$bin" --undecorated --frames 120
"$bin" --desktop --frames 120
```

Record the actual GPU, driver, API version, graphics/present families and
chosen format from stdout. Resize, minimize and restore the interactive window.
Compare the swapchain dimensions with the Retina drawable and check both castle
color phases on screen. Record the original monitor, desktop timing and
windowed geometry, plus the effective result after leaving fullscreen. An
exclusive request must match an enumerated timing on the window's display.
The sample accepts `--exclusive W H 0 0` for the first matching resolution or
an exact fractional refresh with positive numerator and denominator. Check an
impossible resolution for exit 1 and confirm that the desktop timing survives.
Each architecture needs a native run for presentation qualification.

## What ships

| Component | Packaged version and location |
| --- | --- |
| Tower | Universal Mach-O at `Contents/MacOS/TowerVulkanWindow`, minimum macOS 12.0 |
| SDL | SDL 3.2.24 macOS universal framework at `Contents/Frameworks/SDL3.framework` |
| Vulkan loader | LunarG macOS SDK 1.4.363.1, loader 1.4.363, `Contents/Frameworks/libvulkan.1.dylib` |
| MoltenVK | 1.4.2 from the same SDK, `Contents/Frameworks/libMoltenVK.dylib` |
| Driver manifest | Upstream vkcube app's `Contents/Resources/vulkan/icd.d/MoltenVK_icd.json` |
| Notices | `Contents/Resources/Notices` and SDL's framework resources |

The executable searches `@executable_path/../Frameworks`. Its two vendor load
commands name `@rpath/SDL3.framework/Versions/A/SDL3` and
`@rpath/libvulkan.1.dylib`. The driver manifest points three levels up to
`Frameworks/libMoltenVK.dylib` and declares a portability driver. The loader
searches app resources on macOS. SDL's Cocoa backend uses the already loaded
Vulkan entry point and requests the Metal surface and portability enumeration
extensions. Tower sets the corresponding instance flag and enables the advertised
portability subset at device creation. The rendering code and SDL window policy
are shared with the sealed source. [Cocoa implementation](https://github.com/libsdl-org/SDL/blob/release-3.2.24/src/video/cocoa/SDL_cocoavulkan.m) · [Khronos loader discovery](https://github.com/KhronosGroup/Vulkan-Loader/blob/vulkan-sdk-1.4.363.0/docs/LoaderDriverInterface.md#driver-discovery-on-macos)

## Rebuild on Linux x86-64

Use the checked-in Linux x64 bootstrap, LLVM 19, `ld64.lld-19`, Ninja, GNU
coreutils, util-linux `flock`, and `rcodesign` 0.29.0. Expose their executables
and the bootstrap's LLVM shared library on the host search paths. The Tower
compiler emits Mach-O objects. The package links the matching packaged Darwin
runtime for each architecture with the project's LLVM reference linker recipe.
The Linux `--link-executable` entry supports Linux GNU targets. [Tower Mach-O
build workflow](../../../.github/workflows/macho_linker.yml) · [Signing tool](https://github.com/indygreg/apple-platform-rs/releases/tag/apple-codesign%2F0.29.0)

Use SDL's `macos-arm64_x86_64/SDL3.framework` from the release DMG. From the
LunarG SDK use the `macOS/` directory and its sibling `Applications/vkcube.app`.
The evidence includes the Linux extraction commands. Use a matching macOS
`libSystem.tbd` for the system import library. Host 12 used Zig 0.14.1's
public Darwin TAPI stub, SHA-256
`cdb2217019505764ef1c0ede11f4702e5cbc8900aae7759bd08aed08ba5e6b33`.
The runtime on a Mac comes from its OS. [SDL release](https://github.com/libsdl-org/SDL/releases/tag/release-3.2.24) · [LunarG SDK binary and digest catalog](https://vulkan.lunarg.com/sdk/files.json) · [Darwin link stub](https://github.com/ziglang/zig/blob/0.14.1/lib/libc/darwin/libSystem.tbd)

```bash
pkg=scaffolding/examples/macos_window
"$pkg/fetch_notices.sh" "$SDL3_FRAMEWORK" "$PWD/build/mac-notices"
"$pkg/package.sh" "$PWD/build/mac-window" "$SDL3_FRAMEWORK" \
  "$VULKAN_SDK_MACOS" "$LIBSYSTEM_TBD" "$PWD/build/mac-notices"
```

The output is `build/mac-window/Tower-Vulkan-Window-macOS-universal.tar.gz`.
The build retains per-architecture objects, thin executables, source depfiles
and executable link depfiles under `slices/`. The app preserves upstream vendor
binary signatures and framework symlinks. The packager signs the outer resource
envelope and both executable slices locally. The SDK itself, a system-wide
Vulkan installation and validation layers are build or diagnostic inputs.
