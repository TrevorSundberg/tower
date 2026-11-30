# Flat u32 Vulkan handoff, host 4

The Git source bundle contains three local commits above ff33a9a3da7925634631db28b52b74e5def4fd1d. The source commit is e7fc54359dc33db91898d98386f206b7bce667bd. The handoff commit fafc398a653859feb7d5b0dddea296574e6ab664 adds the journal receipt. See handoff-commits.txt and source-bundle-verify.log. To review in a Tower checkout that contains the prerequisite, run the following.

```sh
git bundle verify /path/to/flat-u32.bundle
git fetch /path/to/flat-u32.bundle refs/heads/flat-u32-vulkan-window
git diff ff33a9a3..FETCH_HEAD
```

The leading navigation for the raw evidence is below.

* verified-native.log records the clean pinned-bootstrap build. verified-pair.log and verified/ contain the Vulkan stage commands, validated binaries at both job counts, depfiles and disassemblies.
* verified-build.log and verified-device-commands.log contain the package and execution commands. verified-flat.log contains the selected hardware, layer installation, twelve fenced presents and full-frame CPU results. flat-api.txt is the Vulkan API dump for this final run. direct-draws.txt includes all vkCmdDraw arguments. Eight indirect draws and four direct draws produced twelve presents at two extents.
* flat-frames/ contains the raw capture and CPU reference images and packets. The final run used cmp on this capture. The source README describes each record's header, packet and attachment layout. legacy-frames/frames.bin and verified-legacy.log are the original mode's controls.
* The independent ordinary shader-file window ran 180 frames. mapped-window.xwd, mapped-window.txt and window-samples.txt contain its X11 screenshot, mapped geometry and two corner samples. ordinary-flat.log includes its optional present-extension warning.
* control/ contains the real pipeline error, same-size digest refusal, wrong CPU reference refusal, reference compiler output and signature/body diagnostics. The 1.4.313 Vulkan validation layer stopped a missing producer at vkCreateGraphicsPipelines. mismatch.log is the earlier 1.3.239 layer limitation. An error-only breakpoint setting was used just for the negative.
* fixture.log and fixture-device.log retain the Git-based 2×2 fixture check and separate guarded CPU/Vulkan readback. before/ and after/ cover both shader profiles at jobs 1 and 4 from the initial tree. perf/ contains paired measurements on dcd640ac and its flat-capable build. Wall/user/system seconds and max RSS in KiB are in perf/times.tsv. Sample 0 is warm-up.
* verified-address/ and verified-thread/ retain final sanitized compiler results. The latter includes raw startup failures. The public API-dump and framebuffer qualification used the release compiler and window. The address and thread window probes used the reconciled dcd640ac tree. The leak and TSan limitations, the separate driver outcomes and instrumentation scope are documented in the journal. An empty log after a TSan retry accompanies a validated output in that directory.
* environment/ identifies the compiler, tool downloads and settings. commands/ contains the host orchestration for key checks. The public reproduction path and fixtures are in scaffolding/examples/vulkan_generated_draw/README.md in the source bundle. The archived command logs retain build paths on the original host.
* SHA256SUMS covers every member apart from itself. Run sha256sum --check --quiet SHA256SUMS inside the extracted archive.
