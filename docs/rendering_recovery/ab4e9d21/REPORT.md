# Linux Wayland qualification on host 4

**Pass.** A single instance of the sealed Tower shader game moved between two live Sway outputs, entered desktop fullscreen on each with Alt+Return, and returned to the resized drawable and its pre-toggle position on that output. The manager can accept this behavior for the tested SDL3 Wayland configuration.

| Compositor output | Output origin | Logical / captured pixel extent | Scale | Windowed client origin before → after toggle | Restored drawable |
| --- | --- | --- | --- | --- | --- |
| HEADLESS-1, wl_output@25, SDL display 1 | (0, 0) | 1600×1000 / 1600×1000 | 1 | (105,112) → (105,112) | 511×293 |
| HEADLESS-2, wl_output@27, SDL display 2 | (1600, 128) | 1280×720 / 1280×720 | 1 | (1984,353) → (1984,353) | 511×293 |

Both virtual outputs reported 60000 mHz and stayed active. Sway reported headless make/model, empty serials and empty enumerated mode lists. The table records the granted current modes. Both desktop fullscreen captures filled their respective output. Returning the floating window to HEADLESS-1 preserved its size and put its client at (544,365). Sway chose the new placement on both moves. The observed restore policy preserves the current output's pre-toggle floating geometry and decoration. Global positioning and negotiated fullscreen configuration belong to the compositor.

## Controls and independent observations

The ordinary package entry was open_fragment with its checked-in vertex and fragment modules. PID 2494640 and container 7 persisted from the 720×450 startup through close. Sway IPC resized the floating client and moved the container by output name. Wtype delivered four Alt+Return chords to the focused game through the virtual keyboard. Sway had no fullscreen key binding. The client sent set_fullscreen with wl_output@25 and later with wl_output@27, followed on each by unset_fullscreen. The wl_surface enter/leave events and Sway tree ancestry independently identify the moves. See run1/output-events.txt, the raw trees, controls and keyboard logs.

Grim used per-output screencopy for two empty baselines and for both displays at eight checkpoints. The audit subtracts each output's logical origin before cropping at scale one. Every RGB byte in all eight client crops matched the retained native Tower pixel oracle, including 921,600 pixels at 1280×720. At every checkpoint the other entire output decoded to exactly its empty baseline. The 720×450, 511×293 and 1600×1000 hashes matched the predecessor's signed single-output results. See run1/checks.txt for coordinates, pixel hashes, chain IDs and frame counts.

## Vulkan and layer isolation

The game reported Wayland, llvmpipe, CPU (software), Mesa 22.3.6 (LLVM 15.0.6, 256 bits), device index 0, UUID 6d65736132322e332e36000000000000. Sway used wlroots headless and Pixman. The host's NVIDIA GPU was present in inventory. The explicitly selected Vulkan ICD was lavapipe. Physical monitor scanout, hardware Wayland presentation, exclusive mode switching, mixed DPI, and real refresh timing remain unqualified. This functional check used one game and one private compositor on host 4. Frame counts are trace coverage. No performance comparison was made.

The predecessor shader trace had five swapchains and 282 frames on one output. Its raw trace was reconverted and checked against its signed receipt. The new raw trace has eight swapchains and 282 frames, one Wayland surface and one device. Every acquisition, queue submit, both fence waits per frame, and matching present returned VK_SUCCESS. Each generation includes a three-vertex draw per frame, then a successful device-idle wait before destroying its fence, views and chain. Device destruction preceded surface destruction. GFXReconstruct extracted both shader modules byte-identically to the sealed package. Khronos validation and synchronization checks reported no warning or error. The game closed with status 0 and its container disappeared.

| Transition | SDL display | VkSwapchain handle | Pipeline | Frames |
| --- | ---: | ---: | ---: | ---: |
| A initial | 1 | 11 | 23 | 32 |
| A resized | 1 | 24 | 36 | 37 |
| A fullscreen | 1 | 37 | 49 | 41 |
| A restored | 1 | 50 | 62 | 33 |
| A → B, same drawable | 2 | 63 | 62 | 37 |
| B fullscreen | 2 | 75 | 87 | 40 |
| B restored | 2 | 88 | 100 | 33 |
| B → A, same drawable | 1 | 101 | 100 | 29 |

The predecessor trace audit stopped at “pipeline lifetime or extent” because it looked for a pipeline creation inside each chain's lifetime. The two same-size moves take an existing code path. swapchain.tower recreates when display identity changes. window_shader_fit reuses a live pipeline at the same format and extent. The new audit resolves the pipeline actually bound by each draw, checks its creation and retirement indices, shader stages, scissor extent and color format, and keeps the predecessor's fence, draw and presentation checks. Both the predecessor checker and its diagnostic are retained. The application and its resources ran without changes.

Other diagnostics are retained. A first private APT download requested a system dpkg lock and failed before installation. Download-only with Debug::NoLocking succeeded in a task-owned cache. Sway logged its proprietary host-driver warning and unavailable DRM lease manager on the headless backend. On shutdown swaymsg lost its IPC reply as Sway removed the socket. The process wait succeeded. None of those events interrupted a captured transition.

## Revisions and integrity

The review checkout remained at a580e70af42e67d5309c4121737fa9e21652a9dd. The predecessor's signed records identify the source bundle tip dfa8a01a2e33d6ad625470debaad61031dc4b54d and the underlying window implementation a031354d558d1e3b25fc73857ed4ccd17373d500. All nine required input members and the parent archive matched the assignment manifest. The predecessor signature, its file manifest, the sample's own SHA256SUMS, and all 39 packaged window source blob identities were checked before handoff. The archive input/tower-window-linux-x64.tar.gz is the reused predecessor sample. Its digest is e0a46faf1f448f8df88589593be10c54943bfd2a6c81d01562f0e5c80dd2e629. The executable digest is e2b855ea6c6603caed412515a7637513cc59f69f144287a3daba0062fd2408ba.

The rendering manager identifies 9946307d as equivalent for sdl3_presentation.tower, tower_vulkan_window.tower and window_pipeline.tower. The worker verified their packaged Git blob IDs as 753fdf6b12d046cff59ac952fda53f583b775d53, 297ea7461f107444ac13e5eb97572e0760422b15 and 44c2a1a6f2c2ee622918da3b203ca8a0563512c1 respectively. Independent verification against that integration commit remains open. It was unavailable in this checkout, at the advertised Tower ref tips and through the Tower commit lookup. No source, checkout, branch or deployment changes were made.
