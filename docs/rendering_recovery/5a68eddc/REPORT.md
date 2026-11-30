# Published castle on host 4

The relocated castle passed the native Wayland presentation check on the RTX 3060 Laptop GPU. The game offered only its current timing on the qualified Sway configuration. HEADLESS-1 is a virtual output. Physical scanout and a noncurrent drawable were outside this observation.

## Inputs and commands

The checkout stayed clean at dfa6f2fdc1bde6eaf9241d8988ebea0183fa2801. Both declared input member maps were empty. The archived receipt sizes and SHA-256 values matched, followed by all 96 producer hashes and 76 compositor-recipe hashes. The original checkout, compiler, game and launcher required no edits.

From the assigned Tower checkout, the package and installation commands were equivalent to the following. The private parent in the actual run was /tmp/castle-5a68eddc. Its recipe and producer directories contained the extracted c05b6977 and 80252667 input packets. restore-tools.sh used Debian package downloads and private extraction. The Sway, swaymsg and grim executables matched the prior tool hashes. Netpbm 11.01 came from the two bookworm packages recorded in netpbm.log.

    f=tower-vulkan-window-b111f81d-linux-x64.tar.gz
    b=/tmp/castle-5a68eddc
    git show "2da1b593d4ed5d143135afca957589753b2c3250:playground/examples/downloads/$f" > "$b/$f"
    sha256sum "$b/$f" "$b/producer/$f"
    tar -xzf "$b/$f" -C "$b/unpack"
    mv "$b/unpack/tower-vulkan-window" "$b/Relocated castle"
    (cd "$b/Relocated castle" && sha256sum -c SHA256SUMS)
    bash "$b/evidence/restore-tools.sh" "$b"
    bash "$b/evidence/run.sh" "$b"
    bash "$b/evidence/verify.sh" "$b"

The published archive and producer copy were 1,295,842 bytes each and had SHA-256 811fca8f1d3d118c1fd9646460ae22fcb64358e4298e7297cff8aa1a99b4114d. All 16 package file hashes passed after relocation. installed.maps and installed.live.sha256 identify the running process's executable and the mapped SDL. installed.sha256 lists the complete payload.

| Installed file | SHA-256 |
| --- | --- |
| tower_vulkan_window | 260958436e72cd134dfe1b92147870cab855ea1d6a375d270286f2f548dbe664 |
| lib/libSDL3.so.0 | a7bbfbb34f3218004388f3a70b8e8c4b6132e55d8debc064ccf44512a9618cbf |
| open | 255f964ecbd2261b1ea834507c61221d9a293e1df62e673386cf8c40bc98a55b |

## Observations

The game was invoked from the external working directory through the relocated launcher. run.sh and observer.log give the compositor environment, full commands and observations.

    "$b/Relocated castle/open" --list-display-modes
    stdbuf -oL "$b/Relocated castle/open" --exclusive 640 400 60000 1000 --frames 240
    "$b/Relocated castle/open" --exclusive 1 1 60 1 --frames 1

SDL listed one display and one offer. Its current and desktop timing lines were both 640 400 60000 1000. The original Sway recipe, including the 640×400 output, was used without changing its configuration. The prelaunch output JSON matched the prior Sway run byte for byte. Before, during and after launch, Sway IPC reported HEADLESS-1 at 640×400, 60000 mHz, scale 1, normal transform. Sway reported NVIDIA GBM on /dev/dri/renderD129 and a GLES2 RTX 3060 Laptop renderer. Its log also retained the headless backend DRM FD errors seen in the prior recipe.

The game logged native Wayland WSI, NVIDIA GeForce RTX 3060 Laptop GPU, discrete hardware, driver 615.71.09, UUID ede38fa85d359c56d65f1daa39181f4c and graphics/present family 0. The initial mapping chain was 720×450. The exclusive chains were 640×400, format 37 (RGBA8 UNORM), FIFO, three images. The measured visible focused xdg-shell client and container both occupied (0,0) through (639,399), Sway fullscreen mode 1. The game reported effective_window_mode=3 and presented_frames=240, then exited 0. This is the game's present counter. The run made no performance comparison.

The first captured phase used teal RGB (32,159,191). The reference was the producer's GPU castle capture x11.png, a full 1280×800 drawable with the same phase. Its decoded RGB SHA-256 matched the producer receipt. Using b111f81d's published integer tile rules, verify.sh extracted the 7×9 pattern from the prior 53-pixel tiles at (454,161), enlarged it to 26-pixel tiles, centered it at (229,83) and filled the background from the prior image. The expected image used no samples from the new screenshot. All 256,000 observed RGB pixels matched byte for byte, including 25,688 white castle pixels and 230,312 teal background pixels. Both decoded PPM files had SHA-256 5dfac6cd51473e9b9704b02eb7aec2c633b348163072800da34e5804c141355a.

After exit, the full desktop PNG and the IPC output state exactly matched the before images and state. The focus and geometry returned to the empty workspace. The original observer exited 1 on a byte comparison of Sway's raw trees. workspace.diff records the only difference, the workspace's descriptive representation changing from null to H[]. verify.sh compared the complete trees after deleting that field only on the HEADLESS-1 workspace, and separately checked that both its node lists were empty. Its first offline invocation counted Sway's internal scratch workspace as a desktop too. The final offline check selected the measured output and passed on the same retained files. The original observer log and both verification logs are included. The unavailable timing produced “requested exclusive resolution and refresh unavailable” and exit 1. Sway exited 0 and its private runtime directory drained.
