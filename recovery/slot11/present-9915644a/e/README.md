# Tower Win64 window and Vulkan presentation

Host 11 assignment 9915644a-b10b-4f2f-891c-dab076449772. The review commit is 58744ad2044a8c74d2da355780cb750a78c4ef7d. The public prerequisite is d5b5de138311d0f222e3c8b21c5d2a23cc76e523. The private worker checkout is an isolated local main. The rendering manager owns publication. The shared checkout and todo.txt were preserved.

## Run on Windows x64

Extract portable/tower-vulkan-win64.zip and launch tower_vulkan_window.exe. README.txt includes the Windows commands, required GPU driver, mode controls and exit codes. SDK contains the SDL-independent presenter DLL, import library, C header, Vulkan ABI license and a working Win32 owner executable. The root SHA256SUMS covers the evidence. The ZIP has its own member manifest. ZIP SHA-256 is 6397e2a9756d0e48f2b803acb257e90d7674a3791a3ce9c1aab1ef177b6b6014.

## Build from the received source

source.bundle advertises refs/heads/main over the public prerequisite and contains the Linux producer and Win64 successor. Verify it in a repo containing the prerequisite, fetch that ref, then inspect FETCH_HEAD. The source/ directory also contains the exact producer bundle (SHA-256 513c8426bace95e1b38737d2d62bc81433f93f330da04c52b8b4bb35337a2535), the Win64-only bundle over 415fb1c6, the focused patch, and the x64 Vulkan loader export definition used for the import library. Fresh-source verification recovered the final revision from the two incremental refs, built it and compared the sample, DLL, import lib, owner PE, SDL DLL and license byte for byte.

Run in Bash with LLVM 19 tools on PATH, libLLVM.so.19.1 available to the Tower bootstrap and all input root variables absolute. Use the extracted SDL VC development package and a GNU Win64 sysroot with matching libgcc.a and libatomic.a. The Windows Vulkan loader comes from the system driver. A developer may use the SDK's vulkan-1.lib or regenerate the tested import library.

```bash
llvm-dlltool -m i386:x86-64 -d "$packet/source/vulkan-1.def" -l "$out/vulkan-1.lib"
export VULKAN_IMPORT_LIB="$out/vulkan-1.lib"
scaffolding/examples/build_vulkan_window_win64.sh "$out/sample"
scaffolding/library/graphics/vulkan/build_win64_presenter.sh "$out/owner"
```

The complete journal entry, source hashes, import tables, depfiles and final build logs are in the Git bundle and logs/. Commands in commands/ preserve the host paths used here. The standalone transition fixture entry and independent Tower pixel and CPU checks are in fixtures/. The ordinary sample imports the same Tower source used on Linux. Its Windows entry acquires argc/argv through msvcrt, follows Tower's Windows runtime startup and propagates the exit status. The per-target builders have no private compiler override.

## Measured result

The Win64 guest reported one Quadro RTX 6000, discrete, UUID 26f60f6cead65faf0253a959b2e93a2d, driver 615.71.10, graphics/present family zero. Inspect final-pixels.txt, the PNGs, the corresponding sample stdout and window observations. The Tower checker verified every captured RGB pixel against independent row masks and literal colors. Native Linux's extension-mode positive control used its own real device and root-window captures on the same physical GPU. It is labelled linux-latest in captures/. Wine guest coverage includes FIFO and immediate. Its latest-ready, mailbox, relaxed FIFO, invalid mode, adapter and exclusive denials returned 1. Malformed CLI input returned 2. Each mapped window sample in the mode matrix exited zero via Alt+F4. The interactive resize run had no frame limit.

The event-synchronized transition check passed five final runs at the same source. The desktop and decorated/undecorated placement comparisons, both exclusive requests, impossible request refusal, finite acquisition, minimize zero-extent suspend and post-restore presentation used the ordinary producer functions. The separate window-manager input sequence observed Iconic then Normal, 900×540 at (140,90) before and after. An Xvfb pilot with unknown timing and the pre-fix restore timeouts are preserved. The development/ directory retains earlier iterations. The Windows client test used exactly one HWND/instance/surface, produced 80 red and 80 green frames across two devices, and restored the client list after closing. The exported C entry owns its VkDevice, queues, command pool, views, swapchain and fence. Draw resources on another VkDevice need a separate lifetime/queue-sharing contract.

The runnable Windows package and SDK owner were also executed from a newly extracted directory containing spaces. Package logs record exits through the bounded run and the owner success marker. No native Windows, physical scanout, multi-GPU or private Draw application result is claimed. The CPU fixture, hot process measurements, sanitizer results and their limitations are recorded in the journal at the review commit. The LSan stacks from the Linux SDL2 control mapped to NVIDIA glcore and DBus, 23,368 bytes over 13 allocations. TSan did not complete. Host validation layer insertion and absence of VUID reports under Wine are independent of ASan and do not establish full Win64 sanitizer coverage.
