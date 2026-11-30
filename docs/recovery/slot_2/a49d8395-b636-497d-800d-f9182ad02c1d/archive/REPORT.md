# Host 2 hardware Wayland presentation check

The acceptance gate failed on the RTX 3060. The supplied Tower client created its Wayland surface on the private Weston headless output. The NVIDIA ICD returned VK_SUCCESS and pSupported=0 for each of the six queue families. There was no eligible queue on this surface.

## Identity and inputs

Assignment a49d8395-b636-497d-800d-f9182ad02c1d targets manager commit 06f420e96e024878e2c297806c15a077168406d7. The assignment supplies the equivalence of its 42 compiled Tower dependencies to producer 2879049d. The local read-only checkout was 42af35a8b9d8861abad2c1d981bf09f70559764a and lacked the manager commit object. closure.tsv is the producer's dependency evidence. The unchanged ELF was ac8e53cb5d7c12a476131eb69fcd536c3e3009ff506fd5fd70a13d1a2dc2e250. Both archive digests matched the manifest. The producer's internal SHA256SUMS passed. The scoped SDL3 shared library matched its receipt and was used by the client. inputs.sha256 identifies the binaries, checker, seeded inputs, shader modules and reference. The three SPIR-V files compared equal to sh14, sh15 and sh16 in compute, vertex and fragment order.

## Display and queue evidence

The existing desktop was Xtigervnc/Openbox on :91, 1440 by 900. No running Wayland listener was found initially. NVIDIA Vulkan had presented through X11 on this GPU in 49add9d8. The GLX probe on this display reported llvmpipe and Accelerated: no. The private Weston 10.0.1 X11 backend loaded gl-renderer with the NVIDIA EGL vendor pinned, failed to create its EGL display and exited 1. No nested output came up. The worker account lacked read/write access to card0 and renderD128.

A separate bounded run used the NVIDIA surfaceless EGL platform that successfully initialized in the diagnostic probe. Weston headless with --use-gl enabled a 1024 by 700 virtual output on OpenGL ES 3.2, NVIDIA GeForce RTX 3060/PCIe/SSE2. It advertised zwp_linux_dmabuf_v1 version 3 with NVIDIA modifiers. Weston also logged a DRM device query failure and a pbuffer preservation warning. It continued and served the registry. This output was headless. No physical monitor was observed.

The unchanged Tower client ran with --frames 1 --adapter 0, SDL_VIDEO_DRIVER=wayland, DISPLAY unset and /etc/vulkan/icd.d/nvidia_icd.json. It printed wayland, VK_KHR_wayland_surface, physical_device_index=0, NVIDIA discrete device UUID 4c27900576da6475d3ee6f88f8a0699a and driver 615.71.09. Raw Wayland traffic, the native capture and its decoded API calls are in probe.wl, probe.gfxr and probe.jsonl. Call 3 created VkSurfaceKHR 2 from a live wl_surface. Calls 10 and 11 enumerated six queue families on physical device 3.

| Family | Queue flags | Queue count | Support call | Result | pSupported |
| --- | --- | --- | --- | --- | --- |
| 0 | 15 | 16 | 12 | VK_SUCCESS | 0 |
| 1 | 12 | 2 | 13 | VK_SUCCESS | 0 |
| 2 | 14 | 8 | 14 | VK_SUCCESS | 0 |
| 3 | 44 | 1 | 15 | VK_SUCCESS | 0 |
| 4 | 76 | 1 | 16 | VK_SUCCESS | 0 |
| 5 | 268 | 1 | 17 | VK_SUCCESS | 0 |

The Tower client reported “no graphics/present queue pair on selected adapter”, destroyed its surface and instance, and exited +1 before the timeout. The harness stopped the owned compositor with SIGTERM and Weston returned 0. probe-invocation.log, wayland-probe.sh, test-headless.sh and test-nested.sh preserve the commands, paths, explicit environments and exits. package-uris.log identifies the privately unpacked Debian tool packages by digest. No system installation or display/driver configuration change was made.

## Retained comparison and open checks

The new six false support results agree with the supplied RTX 3090 Sway/GLES2 trace on host 12. Older RTX 3060 X11 presentation and host 12 Pixman/llvmpipe checks are separate results. The supplied 11,372,952-byte frame reference hashes to 6f961402d78eb145e792a8b36f4232cd782b9b7d4c750c056e4340e341dbfd3e. This hardware run reached zero swapchains, acquisitions, submits or presents. Hardware image indices, decoration/fullscreen/restore/resize and the 12 guarded frame comparisons remain open. No generated run, software matrix or timing was requested after this gate failure. The prerequisite for those checks is a Wayland surface for which the selected non-CPU device exposes presentation support.
