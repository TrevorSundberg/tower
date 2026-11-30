# Linux Vulkan window archive delivery, 2026-11-30, host 2

Delivery passed. The pinned README, the HTTPS apex and the independent producer evidence supplied the same archive. The repository verifier passed against the distribution from the workflow that actually published the live Jenkins artifact.

- Source and pinned README at https://github.com/TrevorSundberg/tower/blob/1add1bde3d665fb81ab7f4c4aa12c5abc4691ce1/scaffolding/examples/linux_window/README.md
- README download at https://raw.githubusercontent.com/TrevorSundberg/tower/6c6b5e80bb2d364323cd10c2c24c30c2442ab0ae/downloads/tower-vulkan-window-5824adeb-linux-x64.tar.gz
- Domain download at https://tower-lang.org/downloads/tower-vulkan-window-5824adeb-linux-x64.tar.gz
- Every copy was 1,297,681 bytes, SHA-256 b6ea92cce51b12a91f20e74f3f84d36283c25564ac6009deb7c943945b03b5f5. All 16 entries in the extracted SHA256SUMS passed. The supplied input manifest had no separately required members. Its full 1,574,990-byte packet matched the receipt and its archive member matched the downloads byte for byte.
- https://tower-lang.org/kinmen-build.json gave revision 1add1bde3d665fb81ab7f4c4aa12c5abc4691ce1 and Jenkins site.tar.gz SHA-256 c30ad41c54f0ed0e6df6d775729916d7eb6d94ecb9ad2d16db4fbfbf4ca147b9. This hash comes from the deployment receipt. The workflow checks the Jenkins archive before it uploads the Pages artifact. The independently verified GitHub artifact ZIP has its own digest.
- https://tower-lang.org/deployment-manifest.json SHA-256 4d2bcc57a8b37eca4444bcc5d3173eb7a450c35d3ce5b96c0314a936092b06a5 lists downloads/tower-vulkan-window-5824adeb-linux-x64.tar.gz with the archive SHA above. Real GETs on the unqualified URL and with a fresh query returned HTTP 200 with identical bodies. The closing receipt and manifest matched the initial ones.
- Actions run 46373010273 triggered by 1add1bde3d665fb81ab7f4c4aa12c5abc4691ce1 succeeded with upload and publish both skipped. Run 46379660245 triggered by a1e6a4e75edd11720d3574534b079fcd6eff2fc8 succeeded at upload and deploy. Its artifact contains the verified Jenkins receipt for 1add1bde3d665fb81ab7f4c4aa12c5abc4691ce1. The publish job finished at 08:12:44 UTC. Subsequent run 46380190354 skipped upload and publish. The earlier 10c76410 receipt and 404 were reported by the manager, prior to this check.
- GitHub artifact 15358625139 ZIP, 110208235 bytes, matched GitHub's SHA-256 de2e0f362a6b12f9fb357fd434cd6cae3305afa4bd3b220ca333338866e7ae69. The unauthenticated GitHub artifact API download returned 401. The public nightly.link copy matched the digest obtained directly from GitHub. Its artifact.tar contained a byte-identical hosted receipt and manifest. All 169 local manifest entries passed. The pinned gh-pages manifest has 197 entries and differs from the Jenkins manifest.
- Unmodified verifier from Jenkins source revision 1add1bde3d665fb81ab7f4c4aa12c5abc4691ce1, Node v24.22.3, Playwright 1.65.1, Chromium 159.0.8154.6. Exit 0. All 169 served assets matched (manifest and 168 listed assets, excluding the hosting marker). Desktop and Pixel 7 emulation both completed with empty page error arrays. The real Linux x64 target check passed.
- HTTPS apex returned 200. HTTP apex, HTTPS www and https://trevorsundberg.github.io/tower/ each returned 301 directly to https://tower-lang.org/ followed by 200.
- The checkout at a1e6a4e75edd11720d3574534b079fcd6eff2fc8 remained clean. This delivery review made no project edits. Game pixel and performance runs belong to the existing graphics evidence. All requested delivery checks completed.

## Reproduction

From the Tower checkout, export playground at the Jenkins revision to a temporary directory. Set up the locked dependencies and browser there. Representative commands follow. The verifier command is exactly the command run on host 2.

    git archive 1add1bde3d665fb81ab7f4c4aa12c5abc4691ce1 playground | tar -xf - -C "$scratch"
    cd "$scratch"
    curl -fsSL https://raw.githubusercontent.com/TrevorSundberg/tower/1add1bde3d665fb81ab7f4c4aa12c5abc4691ce1/scaffolding/examples/linux_window/README.md -o readme
    url=$(sed -nE 's@^\[Download[^]]+\]\((https://[^)]+)\).*@\1@p' readme)
    curl -fsSL -D pinned.headers "$url" -o pinned
    curl -fsSL -D hosted.headers https://tower-lang.org/downloads/tower-vulkan-window-5824adeb-linux-x64.tar.gz -o hosted
    wc -c pinned hosted
    sha256sum pinned hosted
    cmp pinned hosted
    tar -xf pinned
    (cd tower-vulkan-window && sha256sum --strict --check SHA256SUMS)
    curl -fsSL https://api.github.com/repos/TrevorSundberg/tower/actions/runs/46379660245/artifacts -o artifacts.json
    curl -fsSL https://nightly.link/TrevorSundberg/tower/actions/artifacts/15358625139.zip -o public-artifact.zip
    jq -r '.artifacts[]|select(.id==15358625139)|(.digest|sub("^sha256:";""))+"  public-artifact.zip"' artifacts.json | sha256sum -c -
    mkdir -p playground/dist
    unzip -p public-artifact.zip artifact.tar | tar -xf - -C playground/dist
    curl -fsSL https://tower-lang.org/kinmen-build.json | cmp - playground/dist/kinmen-build.json
    curl -fsSL https://tower-lang.org/deployment-manifest.json | cmp - playground/dist/deployment-manifest.json
    (cd playground/dist && jq -r '.assets|to_entries[]|.value+"  "+.key' deployment-manifest.json | sha256sum --strict --check)
    cd playground
    node scripts/verify-deployment.mjs https://tower-lang.org/

Host 2 reused an existing Playwright 1.65.1 installation and the existing browser sysroot in LD_LIBRARY_PATH. The report and verifier output are under build/deployment-verification and verifier.log. All response headers, downloaded archive bodies, workflow job decisions, manifest comparisons and producer receipt details in this packet belong to this delivery check.
