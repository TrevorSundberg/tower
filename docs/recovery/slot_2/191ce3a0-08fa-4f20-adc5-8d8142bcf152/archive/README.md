# Native Wayland exit status

Source bundle tip 1216a2aabb3fb400bca0b57f81e114e77660c5cd contains implementation
4ef73f5673af3bc1e2051b97f231644ee928965e and the project journal. Its prerequisite
is public main 141f329f2cf365135333ecc542c8e636eae16e90. Initial start was
431cff2b44da4709b58252d7381f13abdc7ade22. This is a worker handoff.

From the extracted directory run `sha256sum --quiet -c SHA256SUMS` and
`bash verify-results.sh`. From a Tower checkout containing the prerequisite use
`git bundle verify /path/to/source.bundle` and
`git fetch /path/to/source.bundle refs/heads/rendering/wayland-disconnect-status`
for local inspection. See the journal at the tip for the source decision and
measured results. The two untouched predecessor failure streams are in
d5c589c8-evidence.tar.gz under decor-live and shell-solo.

## Standalone records

* pre-* used the baseline. final-* used the accepted implementation. merged-*
  repeated the ordinary controls on the reconciled tree with a byte-identical
  binary. post-* refers to the intermediate implementation that held the
  Wayland frame owner in the outer window function. The final owner retires
  at its original scope. A comment-only exploratory rebuild (reviewed.*)
  changed the emitted object. Removing that comment reproduced final.o and
  its executable. Only the final source is in the bundle.
* SDL stdout identifies the Vulkan device and frame count. stderr contains
  the protocol and SDL events. exit and GNU time record the process result.
  The GDB runs used -return-child-result. Some unsuccessful startup trials
  ended before a first frame; their process exit is recorded in time.
* traced-decor and traced-close-replay log calls from the application ELF's
  PLT. fullscreen-disconnect also traces the generated frame listener destroy
  call site from the tested ELF. The first traced-close driver clicked within
  the panel; it timed out after 14 seconds. The replay moved an obscured
  title bar clear of the panel. Normal acceptance uses the non-debugger runs.
* quit_probe.tower and the linked game test the actual SDL quit with a stale
  unrelated SDL error, withholding that event, and injecting device loss
  after the real idle call succeeds. The real game binaries are in binaries.
* Wayland and X11 live raster captures are in pixels-*. The independent PPM
  match used the Wayland scene crop and the XWD header/stride/masks for X11.
  The failed xwdtopnm conversion and normalized PPM are included. decoded.ppm
  is the checked X11 RGB raster. No hardware Vulkan timing was accepted.
* sanitize.sh and pre-san.sh build instruments and guest objects from the
  public bootstrap. The game map links the host Tower runtime, libc, SDL3
  and Vulkan. The ordinary event loop runs on the main thread. Mesa and SDL
  own their external library threads. Their code was outside Tower IR
  instrumentation. Leak and race findings are in asan-lsan-bounded,
  tsan-bounded, pre-address-bounded and pre-thread-bounded. asan-leaks is
  the three-field-triple shadow setup failure. The initial sanitizer-tool
  link needed its own exported print and reallocate inputs. The final pass
  used x86_64-pc-linux-gnu. The clean direct-shell TSan run is in direct-tsan-1.
* measure.sh runs the two verified binaries interleaved, pinned to CPU 0
  and CPUs 0–3. Trials numbered 0 are warmups. Each time file gives wall,
  user, system seconds and maximum resident KiB. The lvp ICD is the same in
  all graphics runs.

## Replaying on a dedicated display host

Use a checkout of the bundle tip with Debian 12, LLVM and Clang 19, Xvnc,
X11 tools, Openbox, xauth, jq, curl, Bash and the checked-in bootstrap.
From the checkout copy the extracted record directory to .local-check/record.
The scripts derive paths from the checkout. Use private available display
numbers (the trial used :192 and the X11-only close used :193).
For a fresh replay move the four existing merged-{decor,close,bounded,x11}
output directories aside. Then run these commands from the checkout.

```sh
bash .local-check/record/setup.sh
bash .local-check/record/display.sh
```

display.sh starts and drains the private Weston and Xvnc. trial.sh sends
real input and records the actual result. The expected statuses for its
four merged runs in order are 1, 0, 0 and 0. Both bounds are 30.
The local package extractions use the apt metadata and compare checksums.
The SDL library also matches Tower shaders/lib/libSDL3.so.0 from the team's
retained Linux package. Its notices accompany the binaries.

For the controlled failures, on the same display with env.sh sourced, build
the separate Tower wrappers and link them against the qualified app object.

```sh
bootstrap/linux-x64/towerc "$r/quit_probe.tower" --emit object --library --jobs 1 --foundation "$PWD/scaffolding/foundation.tower" -o "$d/probe.o"
cc "$d/probe.o" "$d/merged.o" "$d/runtime.o" -Wl,--wrap=SDL_PollEvent,--wrap=vkDeviceWaitIdle "$d/libSDL3.so.0" "$archlib/libvulkan.so.1" -latomic -o "$d/probe"
bash "$r/trial.sh" probe close fresh-stale
FAIL_RETIREMENT=1 bash "$r/trial.sh" probe close fresh-idle
FAIL_RETIREMENT=1 bash "$r/trial.sh" probe decor fresh-both
WITHHOLD_QUIT=1 bash "$r/trial.sh" probe decor fresh-withheld
```

Expected statuses are 0, 1, 1 and 1. The combined failure records
wayland_display_error=71 before VkResult=-4. The desktop termination uses
the kill action and must run last on its private Weston. GDB_COMMANDS selects
the supplied teardown or callback observer for a separate traced run.
