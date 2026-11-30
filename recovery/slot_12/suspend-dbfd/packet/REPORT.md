# Ordinary window suspension on slot 12

Openbox on virtual X11 passed all three hardware cases in one process. Sway 1.7 on the retained headless configuration exposed no minimized or suspended state to the ordinary Wayland client. No caller change was indicated.

## X11 on the RTX 3090

The production shader window used the discrete NVIDIA GeForce RTX 3090, driver 565.57.01, device UUID cd3d9791fe794e0b3ec29fc16b74d31c, graphics and present family 0. One FIFO client, one frame in flight, GFXReconstruct 0.9.18 with packet flushing and Khronos synchronization validation. Slot 12 has an EPYC 7282, 32 visible logical CPUs and a 15.36-core quota. The target process had eight threads in the sampled idle intervals.

| Openbox action | Completed acquire / submit / present at both idle endpoints | Idle wall seconds | Process CPU seconds | Response observed |
| --- | --- | ---: | ---: | --- |
| Iconify resized 511×293 window, activate it | 57 / 57 / 57 | 2.024 | 0.08 | Counts reached 63 / 63 / 63 about 96 ms after the activation request |
| Alt+Enter, iconify 1440×900 fullscreen, activate it | 148 / 148 / 148 | 2.026 | 0.09 | Counts reached 154 / 154 / 154 about 82 ms after the activation request |
| Alt+Enter back to 511×293, iconify, close through Openbox | 252 / 252 / 252 | 2.025 | 0.09 | WM close request to observed exit 0 took 235 ms, with the frame counts still at 252 |

X11 recorded three server UnmapNotify events, two MapNotify events and a final DestroyNotify on the same client. Each hidden window reported Iconic, _NET_WM_STATE_HIDDEN and IsUnMapped. SDL logged three WINDOW_MINIMIZED events and two WINDOW_RESTORED events. The last minimize ran directly into WINDOW_CLOSE_REQUESTED, QUIT and WINDOW_DESTROYED. Each stabilized hidden interval had zero added Vulkan trace bytes. The timeline also includes the transitions. Frames could finish between issuing the WM request and establishing suspension. CPU is user plus system ticks for all process threads from the paired /proc/PID/stat files, at 100 Hz. Observed utilization was about 4–4.5% of one CPU. Sampled resident sizes were 90,984, 101,096 and 92,904 KiB, constant within each pair. These are short observations, with trace and validation overhead. Response times come from request and observation timestamps, including controller and scheduler latency.

All 149,723 visible pixels in each resized capture matched both the Tower oracle and the earlier live captures. The cropped RGB SHA-256 was 9993a12dd43a35e70f9760953be246468ef270a0f5c00cf659a27fafad92bd9a. Both 1,296,000-pixel fullscreen captures matched the same oracle at the larger extent, SHA-256 1cbfa48709f9b8a6e292769b5252debb9a2d11f0d2467f976d2e09af1f5953ba. Fullscreen remained set after remap. Leaving fullscreen restored the resized client at (719,445) with frame insets (1,1,20,5). The retained 3de329a6 raw shader resize and viewer-drag restore crops independently reproduced the 511×293 digest. The older 65015b16 host fixture passed (320,0) to the presenter directly.

The complete trace contains 252 successful acquisitions, submissions and presentations, 504 successful fence waits and 252 draws across four sequential swapchains on device 4 and surface 2. The frame counts by extent were 9, 93, 94 and 56. Every swapchain reached successful device idle before fence, image-view and swapchain destruction. At hidden close the final present was call 4130, device idle 4132, fence destruction 4133, view destruction 4134–4136 and swapchain destruction 4137. Device, surface and instance destruction followed at 4143–4145. The application logged no validation warning, error or synchronization hazard.

## Sway capability

The previous session had shut down. This run started its retained Sway 1.7 and wlroots 0.15.1 with the same headless 1600×1000 configuration in a private runtime directory. The shader client selected Mesa 22.3.6 llvmpipe. The foreign-toplevel controller sent set_minimized to the identified Tower window. Its subsequent query for state:unminimized succeeded. The screenshot remained byte-identical and completed presents advanced from 9 to 29 between samples. The client bound xdg_wm_base version 2. The protocol defines suspended at version 6 and provides no minimized-state acknowledgement for its minimize request. [xdg-shell protocol definition](https://gitlab.freedesktop.org/wayland/wayland-protocols/-/blob/main/stable/xdg-shell/xdg-shell.xml)

Switching workspaces and covering the shader with a second fullscreen window each withheld frame callbacks. Completed acquire / submit / present counts held at 32 / 32 / 31 and 57 / 57 / 56 over the respective sampled intervals. In both cases the last completed call was a fence wait; the next recorded presentation completed after visibility returned. Neither interval delivered SDL minimized or occluded events. The four visible shader crops before and after the actions matched all 324,000 expected pixels. The shader completed 77 frames and retired its sole swapchain after successful idle. Both clients exited 0. Sway exited 0 after its shutdown IPC socket closed before replying. True Wayland suspension, close from that state, physical display scanout and hardware Wayland remain unverified.

## Source, commands and reproduction

The manifest receipt, both required member digests, the producer signature and all predecessor manifest entries verified. The bundled local main is dfa8a01a2e33d6ad625470debaad61031dc4b54d. Its runtime source is a031354d558d1e3b25fc73857ed4ccd17373d500 on cf554cf2245b926e3a9e52c035b03276fd0ffad2. The supplied source.bundle uses that last commit as its prerequisite. All 39 packaged Tower window inputs matched the blobs in the retained main, including the minimize guard and frame loop. The separately packaged link runtime matched the Linux x64 bootstrap resource. The complete supplied runnable package, compiler, source and shader modules are in tower-window-linux-x64.tar.gz (e0a46faf1f448f8df88589593be10c54943bfd2a6c81d01562f0e5c80dd2e629). The executed ELF is e2b855ea6c6603caed412515a7637513cc59f69f144287a3daba0062fd2408ba. See e/input-check.txt for the SDL and module hashes.

Verify the packet in a private extraction, then create the input directory for the offline capture audit. The audit needs Bash, GFXReconstruct 0.9.18, jq, rg and Netpbm, plus Linux x86-64 for the retained Tower oracle. It regenerates counts and retirement receipts from the raw traces. On slot 12 it uses the retained tool paths. Elsewhere supply these tools on PATH.

```sh
openssl pkeyutl -verify -pubin -inkey results-public.pem -rawin -in SHA256SUMS -sigfile SHA256SUMS.sig
sha256sum --quiet -c SHA256SUMS
mkdir input
tar -xf predecessor-3de329a6.tar.gz -C input
bash cmd/audit.sh
```

cmd/x11.sh and cmd/sway.sh contain the actual live controls. e/x11.commands and e/sway.commands record the invocations. For a same-slot live replay, unpack this packet in a fresh /tmp/suspend-dbfd, extract the predecessor under input, the Linux package under pkg, and both tools/*.deb under tools with dpkg-deb -x. Set the saved e directory aside and create a fresh e. Run each live script once, then run cmd/audit.sh. The live tests need the retained desktop dependencies, Openbox display :91 and existing display permissions. wmctrl 1.07 and wlrctl 0.2.2 were extracted to the private tool directory without installation.

The first offline audit used the TSV field separator to split a space-delimited list of phase names and exited 1. Correcting the audit delimiter allowed the same unmodified captures to pass. The initial shared-checkout pull stopped on an existing unstaged edit. The requested qualification used the retained checked local main and supplied binaries. All changes for this review are in the evidence packet. The signing key is assignment-local. The externally reported archive digest identifies this delivery.
