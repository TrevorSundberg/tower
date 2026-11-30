#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
for prefix in pre final merged; do
 expected=1; if [[ $prefix == pre ]]; then expected=0; fi
 test "$(cat "$prefix-decor/exit")" = "$expected"
 rg -q 'error 4: xdg_surface geometry \(1280 x 792\).*\(1280 x 768\)' "$prefix-decor/stderr"
 rg -q 'connection closed by server \(fatal\)' "$prefix-decor/stderr"
 if rg -q '^presented_frames=' "$prefix-decor/stdout"; then exit 1; fi
 if [[ $prefix != pre ]]; then rg -qx 'wayland_display_error=71' "$prefix-decor/stdout"; fi
 for mode in close bounded x11; do test "$(cat "$prefix-$mode/exit")" = 0; done
 for mode in bounded x11; do rg -qx 'presented_frames=30' "$prefix-$mode/stdout"; done
 for mode in decor close; do
  rg -q 'SDL EVENT: SDL_EVENT_QUIT ' "$prefix-$mode/stderr"
  rg -q 'SDL EVENT: SDL_EVENT_WINDOW_DESTROYED ' "$prefix-$mode/stderr"
  if rg -q "top-level window 'Tower Vulkan Window'" "$prefix-$mode/final.scene"; then exit 1; fi
 done
 rg -q 'SDL EVENT: SDL_EVENT_WINDOW_CLOSE_REQUESTED ' "$prefix-close/stderr"
done
for mode in withheld-quit double-failure retire-failure fullscreen-disconnect; do test "$(cat "$mode/exit")" = 1; done
rg -qx 'wayland_display_error=71' withheld-quit/stdout
awk '/wayland_display_error=71/{a=NR} /VkResult=-4/{b=NR} END{exit !(a && b>a)}' double-failure/stdout
rg -qx 'VkResult=-4' retire-failure/stdout
rg -qx 'Invalid window' unrelated-sdl/stdout
test "$(cat unrelated-sdl/exit)" = 0
rg -qx 'wayland_display_error=32' fullscreen-disconnect/stdout
rg -q '^destroy pending frame callback' fullscreen-disconnect/stdout
for dir in traced-decor fullscreen-disconnect; do
 awk '/^diagnostic wayland_display_error=/{bad=1} bad && /^call vk(AcquireNextImageKHR|QueueSubmit|QueuePresentKHR)$/{nextframe=1} END{exit !(bad && !nextframe)}' "$dir/stdout"
done
for dir in traced-close-replay traced-decor fullscreen-disconnect; do
 for fn in vkDeviceWaitIdle vkDestroyFence vkDestroyImageView vkDestroySwapchainKHR vkDestroyCommandPool vkDestroyDevice SDL_Vulkan_DestroySurface vkDestroyInstance SDL_UnloadObject SDL_DestroyWindow SDL_QuitSubSystem; do rg -qx "call $fn" "$dir/stdout"; done
done
for dir in x11-close-{pre,final}; do
 test "$(cat "$dir/exit")" = 0
 rg -q 'SDL EVENT: SDL_EVENT_WINDOW_CLOSE_REQUESTED ' "$dir/stderr"
 rg -q 'SDL EVENT: SDL_EVENT_WINDOW_DESTROYED ' "$dir/stderr"
done
for img in pixels-wayland/window.ppm pixels-x11/decoded.ppm; do cmp "$img" <(gzip -dc reference-720x450.ppm.gz); done
test "$(cat asan-close/exit)" = 0
test "$(cat asan-decor/exit)" = 1
rg -qx 'wayland_display_error=71' asan-decor/stdout
if rg -q 'ERROR: AddressSanitizer' asan-{close,decor}/stderr; then exit 1; fi
rg -Fq 'recording passed' recording.log
rg -Fq 'passed ordinary, transfer, repeated capture' recording.log
echo 'Native exit, teardown, stale SDL, fault ordering, bounds, pixels and focused recording controls verified.'
