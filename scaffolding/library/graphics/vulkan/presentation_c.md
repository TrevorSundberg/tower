# Present into an existing native window

The window owner controls input, mode requests, events, its Vulkan instance and its surface. Tower creates the logical device, queues, command pool, swapchain and frame fence. The standalone sample uses SDL3. The Vulkan presentation library has no SDL import. [C header](presentation_c.h) · [Tower attachment](presentation_device.tower) · [SDL3 adapter](sdl3_presentation.tower)

## Attach and present

1. Use the live Vulkan 1.3 instance that created the surface. For a new instance, supply the platform's required extension names to the optional `tower_vk_create_present_instance_v1(names, count)`. The caller owns the returned instance. The helper sets the portability enumeration flag when the list includes `VK_KHR_portability_enumeration`.
2. The host creates one surface for its existing window under that instance. Call `tower_vk_attach_surface_v1(instance, surface, adapter_index)` using handles from the same loader. The pair must have a common parent by construction. Retire any previous swapchain and release exclusive presentation use of the surface before attaching. The instance must enable the relevant surface extensions and the selected device must support Vulkan 1.3 dynamic rendering and presentation. Null means attachment failed. The host retains both handles across failure.
3. On the event thread call `tower_vk_present_clear_v1(presenter, width_px, height_px, display_token, mode, &clear_color)`. Use a stable 32-bit identifier for the active display, zero width or height while minimized and `VK_PRESENT_MODE_FIFO_KHR` for the default. A changed display token or extent causes recreation. `PRESENTED` counts one queue presentation, `RETRY` asks for another event iteration, and `SUSPENDED` asks the owner to wait for a drawable. On `FAILED`, detach. Use the `TOWER_VK_` prefix from the header. Serialize access to each presenter.
4. Call `tower_vk_detach_surface_v1(presenter)` to drain and consume it. The host can now reuse the surface and instance or destroy them in that order before disposing of its window. A return of zero reports device loss during retirement.

The C entry presents a float RGBA clear. The Tower entry `present_frame_with` also accepts a typed command-recording callback inside the color rendering pass. Use the two calls below for a renderer with its own device and swapchain. [Frame recording and status handling](swapchain.tower)

## Present a frame on the renderer's existing queue

Include `presentation_c.h` in C or import `library.graphics.vulkan.queue_presentation` in Tower. The Tower client module contains external declarations and handle types. The implementation lives in `borrowed_present.tower`.

1. Pass the enumerated present modes to `tower_vk_choose_present_mode_v1(modes, count, vsync, &mode)`. A nonzero vsync value requests FIFO. Zero requests immediate. A return of one writes the requested mode. A return of zero leaves the destination intact and lets the host diagnose the unavailable mode. The host selects the surface format and image usage independently.
2. After a successful submit that signals a binary semaphore for the acquired image, call `tower_vk_present_wait_one_v1(queue, chain, index, presentReady[index])`. Supply the selected semaphore **value**. The function calls `vkQueuePresentKHR` once, with that wait, one swapchain, the index and a null results array. It returns the signed `VkResult` to the caller. The caller serializes queue access, handles resize and retains ownership of all four inputs. A render fence covers the submitted graphics work. Reuse of the presentation semaphore also requires evidence that presentation consumed it. Draw owns its image-indexed semaphores and drains the device when rebuilding. Its offscreen renderer bypasses WSI.

On Linux x64 these entries can be linked separately from the surface-owning presenter:

```bash
v=scaffolding/library/graphics/vulkan
tc=bootstrap/linux-x64/towerc
"$tc" "$v/borrowed_present.tower" --foundation scaffolding/foundation.tower --library --jobs 1 --target x86_64-linux-gnu --depfile borrowed_present.d -o borrowed_present.o
ld -shared -z defs -soname libtower_borrowed_present.so borrowed_present.o -l:libvulkan.so.1 -o libtower_borrowed_present.so
"$tc" "$v/borrowed_present_checks.tower" --foundation scaffolding/foundation.tower --library --jobs 1 --target x86_64-linux-gnu -o checks.o
"$tc" --link-executable checks.o --link "$PWD/libtower_borrowed_present.so" -o checks
LD_LIBRARY_PATH="$PWD${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" ./checks
```

The executable supplies the recording Vulkan function. It checks seven selection cases and five signed results, the acquired index and the selected semaphore. The full presenter build below exposes both entries alongside the four surface-owner calls. The separate Linux DSO and recording test were exercised on the control host. The example below exercised these entries on a live RTX 3090. Draw’s island window is tracked separately. [Recording client](borrowed_present_checks.tower)

## Host mappings

| Owner | Required extensions and surface | Drawable and policy |
| --- | --- | --- |
| SDL2 on Linux or Deck | Call SDL2's two-pass window-specific extension query, create the instance if needed, then use SDL2's three-argument surface creator on that window. | Read physical pixels with SDL2's Vulkan drawable query and use the current display index. Draw owns its resizable window and desktop/borderless fullscreen transitions. |
| Win32 | Enable `VK_KHR_surface` and `VK_KHR_win32_surface`. Use the owner's `HINSTANCE` and `HWND` with `vkCreateWin32SurfaceKHR`. | Supply DPI-aware client pixels and an identifier for the current monitor. Keep the message pump serviced during WSI operations. The existing XInput owner handles input. |
| Standalone SDL3 sample | SDL3 supplies its extension array and creates the Vulkan surface with the resulting instance. | The sample supports resizable, undecorated, desktop fullscreen and enumerated exclusive requests. The owner verifies each effective state on the target display. |

The SDL2 boundary uses the SDL2 signatures and return conventions. [Extension query](https://wiki.libsdl.org/SDL2/SDL_Vulkan_GetInstanceExtensions) · [Surface creation](https://wiki.libsdl.org/SDL2/SDL_Vulkan_CreateSurface) · [Drawable size](https://wiki.libsdl.org/SDL2/SDL_Vulkan_GetDrawableSize) · [Khronos Win32 surface contract](https://docs.vulkan.org/refpages/latest/refpages/source/vkCreateWin32SurfaceKHR.html)

SDL3 3.2.24's Cocoa backend requests Metal surface and portability enumeration. Tower also enables `VK_KHR_portability_subset` when the device advertises it. Both macOS presentation and effective exclusive display switching require platform qualification. The Linux host-owner check exercises the two modes confirmed for Draw. The Deck, native Win32, macOS and Draw's application were outside this run. [SDL3 Cocoa implementation](https://github.com/libsdl-org/SDL/blob/release-3.2.24/src/video/cocoa/SDL_cocoavulkan.m)

## Reproduce on Linux x86-64

Use the LLVM 19 and system Vulkan setup in the sample's build instructions. The following Bash commands use its `tc`, `out`, `sdk` and `lib` variables and its trimmed `runtime.bc` and `runtime.o`. Set `SDL2_LIBRARY` to the system SDL2 runtime path if it differs. [Build setup](../../../examples/tower_vulkan_window.md#build-and-open)

```bash
v=scaffolding/library/graphics/vulkan
flags=(--foundation "$PWD/scaffolding/foundation.tower" --jobs 1 --target x86_64-linux-gnu)
"$tc" "$v/presentation_c.tower" --library --emit llvm-optimized "${flags[@]}" --target x86_64-unknown-linux-gnu -o "$out/presentation.ll"
llvm-link-19 "$out/presentation.ll" "$out/runtime.bc" -o "$out/presenter.bc"
api=tower_vk_create_present_instance_v1,tower_vk_attach_surface_v1,tower_vk_present_clear_v1,tower_vk_detach_surface_v1,tower_vk_choose_present_mode_v1,tower_vk_present_wait_one_v1
opt-19 -passes=internalize,globaldce -internalize-public-api-list="$api" "$out/presenter.bc" -o "$out/presenter-api.bc"
llc-19 -relocation-model=pic -filetype=obj "$out/presenter-api.bc" -o "$out/presenter-api.o"
x86_64-linux-gnu-ld -shared -z defs -soname libtower_presentation.so "$out/presenter-api.o" \
  "$lib/libvulkan.so.1" "$lib/libc.so.6" -o "$out/libtower_presentation.so"

"$tc" "$v/sdl2_owner_checks.tower" --emit object "${flags[@]}" --depfile "$out/sdl2_owner_checks.o.d" -o "$out/sdl2_owner_checks.o"
"$tc" --link-executable "$out/sdl2_owner_checks.o" --link "$out/runtime.o" --sysroot "$sdk" \
  --link "$lib/libvulkan.so.1" --link "$lib/libatomic.so.1" \
  --link "${SDL2_LIBRARY:-$lib/libSDL2-2.0.so.0}" --link "$out/libtower_presentation.so" -o "$out/sdl2_owner_checks"
LD_LIBRARY_PATH="$out${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
  VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation \
  VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT "$out/sdl2_owner_checks"
```

The executable checks rejected extension lists, adapter and present mode, resizes its window, switches to desktop fullscreen, detaches, restores windowed geometry and reattaches using the same handles. Success prints `SDL2 same window, instance and surface passed (244 frames)`. On host 12, both the RTX 3090 and llvmpipe showed a red 1440×900 desktop and a green 384×224 restored drawable. Every captured pixel matched its reference. [External-owner check](sdl2_owner_checks.tower)

For an incremental build, attach the object depfile to the client object rule. The split linker in this bootstrap takes explicit inputs on the executable rule. Keep the client object, runtime object, runtime-host-linux-x64.ll, Vulkan, libatomic, SDL2 and presentation DSO paths on the executable depfile. A Ninja replay on private copies touched each of these seven inputs independently. Every touch rebuilt the executable once, the following build was clean, and the client object required no recompilation. [SDK split-link contract](graphics_so_linux.md)

### Exercise a host that submits and presents on one queue

The example requires VK_EXT_swapchain_maintenance1 and a chain that can still be acquired while retiring the final presented images. The existing four-entry SDL2 client also ran against this six-entry DSO.

Build the borrowed-queue client against that same DSO. Set `SDL3_LIBRARY` to
the SDL3 runtime path and launch on a Vulkan-capable display.

```bash
"$tc" scaffolding/examples/borrowed_queue_window.tower --emit object "${flags[@]}" \
  --depfile "$out/window.o.d" -o "$out/window.o"
"$tc" --link-executable "$out/window.o" --link "$out/runtime.o" --sysroot "$sdk" \
  --link "$lib/libvulkan.so.1" --link "$lib/libatomic.so.1" \
  --link "$SDL3_LIBRARY" --link "$out/libtower_presentation.so" -o "$out/window"
printf '%s: %s\n' "$out/window" "$out/window.o $out/runtime.o $PWD/bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll $lib/libvulkan.so.1 $lib/libatomic.so.1 $SDL3_LIBRARY $out/libtower_presentation.so" >"$out/window.d"
export LD_LIBRARY_PATH="$out:$(dirname "$SDL3_LIBRARY")${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"$out/window" --capture
"$out/window" --raw --capture
```

Success prints `48 marker frames and four retired swapchains`. Each phase
draws a white 32×20 rectangle at (8,12). The expected backgrounds in order
are red, green, blue and yellow. Host 12 matched every displayed RGB channel
in both paths. [Results and limits](../../../../docs/temporal-opcode-research-journal.md#borrowed-queue-presentation-on-host-12)

## Win64 DLL and HWND owner

The packaged host 11 DLL exports the four presenter operations at ordinals 1–4. The integrated build adds the mode chooser at 5 and the single-wait present at 6. The package available from that host run contains the four-entry build. It imports Vulkan and system runtime functions. Link your x64 client to `tower_presentation.lib` and deploy `tower_presentation.dll` beside that client. Keep the instance and surface live through the final detach. The SDK contains the header and a Tower USER32 test PE. [Build script](build_win64_presenter.sh) · [Win32 owner source](win32_owner_checks.tower)

Run `win32_owner.exe` in the SDK directory. The client uses its own Vulkan instance, HINSTANCE and one HWND to create a Win32 surface. It sets process DPI awareness and passes its client rectangle in pixels. On a single monitor it presents 80 red frames, detaches, then reattaches and presents 80 green frames on the same handles. Success prints `Win32 same window, instance and surface passed (160 frames)`. The client destroys the surface, instance and window. Host 11 observed one 424×277 client throughout both attachments and verified every pixel on Wine.

The v1 presenter creates a VkDevice on the selected physical adapter. Draw resources already owned by another VkDevice need an explicit device/queue borrowing or interop contract, including synchronization and retirement. A second physical GPU would not make existing logical-device handles transferable. Host 11 exposed one physical adapter. Draw integration and native Windows validation remain separate.
