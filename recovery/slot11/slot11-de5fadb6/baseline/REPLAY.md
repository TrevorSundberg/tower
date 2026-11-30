# Host 11 browser comparison

Work in a private directory on a Linux host with a Vulkan-capable Quadro. The
raw PNGs are headed Chromium compositor captures. All browser and package
downloads were ordinary public reads. Only the authorized experiment member
is needed to run the second arm.

1. Copy scripts from this packet into the private directory. Create evidence/raw.
   Run `bash freeze.sh`. This retrieves both public identity records and checks
   their pinned SHA-256, then checks every file size and digest. If the public
   deployment moves, obtain the exact public file bytes by their recorded hashes
   before replay. Serve only the frozen site directory.
2. Create sdk/deb and sdk/root. From sdk/deb run
   `xargs -a ../../runtime-package-names.txt apt-get download`, then
   `sha256sum --strict -c ../../runtime-packages.sha256` and
   `for deb in *.deb; do dpkg-deb -x "$deb" ../root; done`.
   On the assigned worker the system provides the NVIDIA driver and ICD,
   Xvnc, Openbox, Node and Python 3 with Pillow and NumPy.
3. Run `bash host.sh` in a separate terminal. Run each browser to exit
   before starting the next. Use `bash arm.sh c` and
   `bash arm.sh tower /private/path/to/assigned.wasm`. Use fresh arm
   labels and profiles for repeat runs. Never put the private member under site,
   in a profile archive or in an evidence packet.
4. Run `node abi.mjs c site/draw.wasm`,
   `node abi.mjs tower /private/path/to/assigned.wasm`,
   `node abi-compare.mjs` and `python3 pixels.py c tower`.
   Keep input manifests and raw outputs with these commands. The percentage
   of differing pixels is changed / pixels. Channel MAE covers all RGB bytes.
   Bin classification uses the DOM bounds from both captures and includes
   every pixel. The island's in-canvas FPS occupies scene pixels outside the
   DOM rectangles. Use json outputs for pointers, byte spans, GPU counts and
   actual geometry. The live picture has no common simulation time.

For a managed display lifetime, run `bash host-arm.sh arm c-fixed` instead
of starting host.sh separately. For the ordinary default-query progressive
streaming check use `bash host-arm.sh live live-c2` and
`bash host-arm.sh live live-tower /private/path/to/assigned.wasm`.
`python3 audit-requests.py c-fixed` checks all observed page responses
against the manifest. Use the arm's raw directory name for other runs.
