# Visible Linux castle on exclusive startup

**Yes.** On rendering host 2, one primary output presentation showed a decorated window containing the complete white castle on teal. The primary presentation before it and the next one were clean desktop. The compositor issued the next primary presentation 20.410 ms after the castle. Zero primary presentations showed decoration alone. This answers whether the release can show game content there on this virtual configuration. Physical panel scanout, launch frequency across hosts and uninstrumented timing remain unmeasured.

## Inputs

Read-only checkout f725e22fccfc52d151a58dd3fe662e4d65f61e15. Published source b63a32f896a3dd8b9c00e6bf05b3751554fb891a, executable build source 85204df43a267f8609d2e33e3adaf286e945704d. Game, native-window and mode-selector files match between these two source refs and the receipt copies. Public archive playground/examples/downloads/tower-vulkan-window-b63a32f8-linux-x64.tar.gz, Git blob f98a3cdb7f271253ebbecc4e3c50a29a8eabb2c3, SHA-256 354c643e1d54e42ab975ca7714516b5ae345701dff1c3ab9bd70a8326769d174. All 16 package checks passed. Installed and live ELF SHA-256 2c52011b3b58b6be344b7d706440dfb3a4eb7119ca48da462971ee046bfd99fe. Packaged SDL 3.2.24. Input receipt 73005796 had zero separately required members. Its 723352 bytes, SHA-256 33f531ed6bbb0cc78c119902afde7e6c23842e2a27f4c360ca7e4fce6d3fc269 and all 91 indexed files verified.

The unchanged Sway configuration and identical mode listing establish the mapping below. The initial IPC output state shows focus on HEADLESS-1. The compositor recorded a clean presentation of both desktops before the launcher ran.

| Role | Sway output | SDL ID | Game Wayland object | Desktop and origin |
| --- | --- | --- | --- | --- |
| Initially focused primary | HEADLESS-1 | 2 | wl_output@25 | 1280×800 at (0,0), 1× |
| Exclusive target | HEADLESS-2 | 1 | wl_output@27 | 1600×1000 at (1280,0), 2×, 800×500 logical |

Only SDL display 1 offered 1600×900 at 60000/1000 Hz. The game launched through its packaged open script with --display 1 --exclusive 1600 900 60000 1000 --adapter 0 --frames 36. The shorter frame bound ends the recording after steady fullscreen. The selected adapter was Mesa 22.3.6 llvmpipe, LLVM 15.0.6, 256 bits, CPU Vulkan, FIFO, LP_NUM_THREADS=1. Sway 1.7, wlroots 0.15.1, headless backend, Pixman and SHM. Host 2 has a Ryzen 5 3600 with affinity 0–11 and 11.52 CPU quota. An RTX 3060 was present. All output results below use software rendering.

## Output frames and Wayland ordering

run2 completed with game and compositor status 0. Sequence numbers are per-output wlroots commit IDs. Times below are the PRESENT event's monotonic timestamp in milliseconds relative to primary sequence 6 (2339447913.788 ms).

| Output | Sequence | Relative ms | Pixels |
| --- | ---: | ---: | --- |
| Primary | 2–5 | −391.286 to −178.528 | Uniform clean desktop, including early post-map updates |
| Primary | 6 | 0.000 | Decorated castle, 720×450 game content at (280,175) |
| Secondary | 4 | +1.680 | Clean desktop |
| Primary | 7 | +20.410 | Clean desktop again, identical to pre-launch |
| Secondary | 5 | +23.222 | Full-output castle, matching the 800×500 drawable scaled 2× |
| Secondary | 6 | +45.658 | Full-output castle matching receipt 73005796's settled 1600×900 drawable |
| Secondary | 7–40 | through +712.464 | Same settled pixels through the frame-bound run |

run2/compositor.log interleaves server-side Wayland messages, Sway transactions and the output observer on the same compositor thread. These line numbers give the ordering without subtracting different clock domains.

- Lines 691–714 show the first non-null surface commit, Sway's floating rule on workspace 1 and the 720×450 configure. Line 727 sends the only startup fullscreen request to wl_output@27.
- Lines 891 and 913–916 identify a 1600×900 client buffer committed with a 720×450 viewport destination. Primary output 5 still has clean pixels. At 943–946 Sway applies the timed-out first transaction and sends surface 39 its primary enter. At 955–961 primary 6 has game pixels, secondary 4 is clean.
- At 1119 and 1139–1142 the game then attaches and commits the 800×500 buffer. The compositor applies the ready transaction and emits primary leave then secondary enter at 1146–1148. Primary 7 is clean and secondary 5 shows the castle. The recorded primary castle therefore preceded the 800×500 commit that motivated this check.
- At 1337–1344 the secondary receives the next composition after a 1600×900 buffer commit. The steady Sway tree assigns the 800×500 logical fullscreen client to HEADLESS-2. The game reports mode 3, SDL display 1, 1600×900 drawable and 36 frames presented.

The primary sequence 6 client contains exactly 30,780 white pixels and 293,220 pixels of RGB (32,159,191). Its full white mask matches the 7×9 castle fixture scaled to 189×270 in the 720×450 client. The title and borders sit outside that rectangle. check-pixels.sh compares all 324,000 client pixels via palette and mask. It also verifies the first secondary castle's full mask and the decoded pixels of both desktops and steady fullscreen against the retained receipt. That receipt supplies the post-grant controls.

## Coverage and limitations

An independent listener registered in the compositor before initial output configuration. It copied each committed output buffer through read-only wlroots buffer access to tmpfs, preserving unmodified XRGB8888 bytes, stride, dimensions and output identity. PRESENT and COMMIT events are joined by output name and sequence. FRAME events log refresh opportunities for which the backend may reuse the existing pixels. No image inferred from a client commit or synthetic video duplicate enters the sequence.

Sequence 1 on each output changed configuration without a pixel buffer. All 7 primary buffer commits (2–8) and all 40 secondary buffer commits (2–41) paired one-for-one with successful PRESENT events and full copies. No gaps in committed pixels from before launch through steady fullscreen. Repaint intervals vary, including 178.528 ms between primary 5 and 6. The headless output kept the preceding composition in intervals without a new commit. Output observation and protocol logging can change scheduling. The recorded duration belongs to this run. The headless backend reported flags 0. There is no physical scanout measurement.

run1 got the same per-sequence pixel hashes, with 24.679 ms between primary 6 and 7. Its game exited 0, but the first driver's IPC exit/cleanup ended with compositor status 139 after observation. The first script, recorder, logs and frames are retained. The final driver uses one SIGTERM after the observation and the recorder detaches all listeners on output destruction. The run2 completion results above refer only to that clean run.

## Evidence and replay

The per-run raw.sha256 lists every captured frame in sequence. raw/<SHA256>.raw.gz stores each distinct byte string once. Output dimensions and byte strides are logged with OBS CAPTURE. Per-run PNGs are lossless RGB views of the first occurrence of each distinct raw buffer. Inspect run2/HEADLESS-1-00006.png for the primary castle, and run2/HEADLESS-1-00002.png for the identical desktop on either side. The older receipt is included intact.

To replay on Debian 12 amd64, extract this packet as $D/evidence in an empty private scratch root. Extract the 73005796 archive into $D/prior. Follow its REPORT.md package URL and private extraction commands, using the *current assignment* checkout f725e22f for the public package and $D/prior for the three retained Debian plans/checksums. Obtain libwlroots-dev, libwayland-dev, libpixman-1-dev and libdrm-dev from the Debian package index, verify the complete set against evidence/debian.sha256, and extract them into the same $D/root. The rest of the capture is:

```bash
I=$D/root/usr/include
gcc -shared -fPIC -O2 -Wall -Werror -I"$I" -I"$I/pixman-1" "$D/evidence/output_observer.c" -o "$D/observe.so" -ldl
bash "$D/evidence/run.sh" "$D" replay
bash "$D/evidence/pack-frames.sh" "$D" replay
cat "$D/evidence/replay/"{sway.status,game.status}
```

The included check-pixels.sh uses the retained run2 sequence IDs. Replay sequence IDs can vary with scheduling. Use the replay's presentation.log and raw.sha256 to identify its primary transition. This was a review of a released binary. No Tower checkout, journal, publication or deployment change was made.
