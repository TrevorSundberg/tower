# First visible composition on the selected Wayland output

Pass on host 4. In each of six final candidate launches every primary composition was the clean desktop, including the area where Sway had drawn the release's title and borders. The secondary's first visible game pixels already matched the complete sealed steady castle. All six interleaved launches of the unmodified release showed that castle in a decorated window on the primary for one presentation. The request selected SDL ID 1 at 1600×900, 60000/1000 Hz. Every game reported the grant and 36 counted frames.

## Source and evidence

`review.bundle` requires published Tower `3e17e1da3125d7cf43f60638d1e4dbacea37eab9`. The source commit is `ad2b4b0f93eeb95fabbcd442e1fe715f3e643006`; the review head with the project journal and guide is `24c339488ad3f56f49b9d88d44e2dd6d5e978344`. Original base `1b8caf7b`, tested before rebase at `1104fbdd`. The clean ordinary object build after rebase reproduced the object and ELF hashes in pre-rebase.sha256. The extra rebased pair repeated the composition check. The ELF under bin/ is the review artifact. The Git tree carries source and documentation. The published download supplied the sealed baseline and the SDL shared library for both arms.

The complete input receipt 154284b7 is included. Its SHA-256 matches input-manifest.json, which specified zero separate members. Its contents, nested 73005796 receipt, baseline package contents and Debian inputs were checked against their indexes. All five distinct output buffers produced by this host match their retained predecessors byte for byte after decompression. See raw-compare.log, prior-check.log, control-check.log, package-check.log, debs-check.log, identity.txt and the individual live executable hashes.

## Observations

Sway 1.7, wlroots 0.15.1, Debian Pixman headless compositor, packaged SDL 3.2.24, Mesa llvmpipe 22.3.6/LLVM 15, CPU Vulkan, adapter 0, FIFO, LP_NUM_THREADS=1. Host 4 has a Ryzen 7 5800H, CPUs 0–15, 15.36 quota, and an unused RTX 3060 Laptop GPU. Each launch had a fresh game and compositor on the same warm host. The original observer copies compositor buffers from before launch through exit. Frame opportunities without a buffer reuse the preceding composition. Sequence 1 is configuration-only. Sway's retained floating rule applies to all app IDs. Focus was on HEADLESS-1 at launch. No live screencopy client was used during the paired measurements.

| Six paired launches | Sealed b63a32f8 | Source candidate |
| --- | ---: | ---: |
| Primary frames differing from desktop | 6 of 42 | 0 of 18 |
| Per-run flash duration | 18.809–20.141 ms | 0 presentations |
| Secondary castle compositions per run | 37 of 40 | 37 of 39 |
| First secondary castle after launch marker | 272.183–273.403 ms | 70.617–72.018 ms |
| First settled castle after launch marker | 290.355–292.028 ms | 70.617–72.018 ms |

timings.txt gives monotonic output PRESENT times relative to the pre-launch marker and elapsed/user/system time and peak RSS. The clock sample immediately precedes the command invocation and includes process startup. These values describe observed virtual output timing. No physical panel scanout or hardware rendering was measured.

For the representative pair, see measured-public-1 and measured-candidate-1. In the release compositor log, first non-null attach is line 684, fullscreen request is 718 and surface enters primary then secondary at 935 and 1137. In the candidate log the request names wl_output@27 on line 484, before first attach at 699. The only output enter is 905, on the secondary. The primary was 1280×800, SDL ID 2 at (0,0). HEADLESS-2 was 1600×1000, scale 2, ID 1 at (1280,0). The exclusive resolution used a 1600×900 client drawable. Each candidate presented only clean desktop on primary sequences 2–4 and clean desktop then the full settled castle on secondary sequences 2–40. The first candidate castle was secondary sequence 4. All six steady trees and game logs passed the ID/mode/timing/frame checks. Both programs and all paired compositors exited zero.

Every run has raw.sha256 for every captured buffer, PRESENT/COMMIT/CAPTURE sequence lists, compositor and client traces, output state, steady tree and lossless PNGs. raw/ holds the exact compressed XRGB8888 bytes keyed by SHA-256. pack-frames.sh checks contiguous compositor commits, matching presentation and capture IDs, file count and independently readable buffers. measure.sh checks every primary hash against the complete baseline desktop, every secondary hash against the desktop or the retained settled castle and the granted state. In the release each primary sequence 6 matches the retained decorated castle. The secondary starts with the older scaled castle before the settled one.

## Restoration and limits

The existing Alt+Enter observer on a 1600×900 startup timing verified the restored 720×450 client, the 1440×900 drawable on the secondary, the 720×450 drawable after moving to primary and refusal of the now-unavailable timing. See run/ and restore-check.log. The 800×600 control resized the client to 507×266 on the primary, re-entered exclusive fullscreen there and then restored the exact resized rectangle. See exclusive/ and positive-check.log. Startup fullscreen on the secondary left the primary focused on this Sway setup. The positive checker originally assumed focus had followed the game, which caused a check failure. All post-focus assertions use the same focused PID and container. The driver gave the game focus before sending keys. Sway decides the initial floating origin and keyboard focus.

Both directions of the existing SDL_SetWindowFullscreenMode redirect fixture, missing display and missing timing returned 1 with their expected diagnostic before a counted frame. Windowed, automatic desktop and automatic exclusive controls each presented eight frames. The two Tower display policy tests passed. See cases/ and check-builds.log.

The first early-request prototype (trial/) passed the compositor pixels. The next prototype (candidate1–6) retained separate mapping and display confirmation presentations. Its first floating configure deducted decorations, yielding 716×423; see trial-restore/. The final source saves the actual initial logical size and requests it once at the first Alt+Enter exit. The measured-* directories use this final source. baseline1–3 and all measured-public-* use the sealed ELF. The first raw output-state check found Sway had changed focus after closing the release. The corrected comparison checks all other output fields and retains both original focus values. No output observation was discarded.

The first private linker setup lacked the rpath-link to GBM. The sanitizer tool's initial minimal runtime omitted print/reallocation exports. Logs retain the failures. address-1 faulted while initializing ASan stack shadow with the three-field triple; the full Linux triple gave a successful 36-frame ASan/LSan launch in address-2. thread-1 through thread-9 and thread-nonpie-1 failed runtime startup on the container personality check. thread-nonpie-2 completed with no TSan diagnostic. Both completed builds used the ordinary SDL entry, the checked runtime and system llvmpipe, kept loaded for leak attribution. See sanitized-run.sh, the link maps and the frame-loop access sites. SDL, the host runtime and Mesa were outside game IR instrumentation. Tower's IR tool has address and thread modes, with no native source-level UBSan pass.

## Replaying the paired observation

From a Tower checkout with the bundle prerequisite, verify the packet SHA256SUMS and bundle, then check out its review head in your review workspace. On Debian 12 amd64 use the repo's LLVM 19, GCC, GNU binutils, GNU time, jq, rg, Perl, standard graphics system-library dependencies and font packages. Set P to the absolute extracted packet directory. Start with an empty .work in the review checkout.

```bash
set -euo pipefail
(cd "$P" && sha256sum --quiet -c SHA256SUMS)
git bundle verify "$P/review.bundle"
D=$PWD/.work
E=$D/evidence
mkdir -p "$E" "$D"/{build,prior,control,root,public,debs,candidate/tower-vulkan-window}
cp "$P"/{run.sh,pack-frames.sh,output_observer.c,sway.config,measure.sh,timings.sh,build.sh} "$E/"
tar xzf "$P/154284b7.tar.gz" -C "$D/prior"
(cd "$D/prior" && sha256sum --quiet -c SHA256SUMS)
tar xzf "$D/prior/73005796.tar.gz" -C "$D/control"
(cd "$D/control" && sha256sum --quiet -c SHA256SUMS)
a=playground/examples/downloads/tower-vulkan-window-b63a32f8-linux-x64.tar.gz
echo "354c643e1d54e42ab975ca7714516b5ae345701dff1c3ab9bd70a8326769d174  $a" | sha256sum -c -
tar xzf "$a" -C "$D/public"
(cd "$D/public/tower-vulkan-window" && sha256sum --quiet -c SHA256SUMS)
(cd "$D/debs"
 while read -r url file; do curl -fsSL "$url" -o "$file"; done < "$P/debian.urls"
 sha256sum --quiet -c "$P/debian.sha256"
 for f in *.deb; do dpkg-deb -x "$f" "$D/root"; done)
I=$D/root/usr/include
gcc -shared -fPIC -O2 -Wall -Werror -I"$I" -I"$I/pixman-1" "$E/output_observer.c" -o "$D/observe.so" -ldl
bash "$E/build.sh"
cmp "$D/build/tower_vulkan_window" "$P/bin/tower_vulkan_window"
cp "$D/public/tower-vulkan-window/open" "$D/build/tower_vulkan_window" "$D/candidate/tower-vulkan-window/"
ln -s "$D/public/tower-vulkan-window/lib" "$D/candidate/tower-vulkan-window/lib"
bash "$E/measure.sh"
bash "$E/timings.sh"
```

The acceptance comparison uses full output buffer bytes. A different compositor, output geometry, color phase or presentation sequence needs its own interpretation. The project journal records the provenance and observed scope.
