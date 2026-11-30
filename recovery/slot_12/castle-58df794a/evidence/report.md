# Relocated Linux castle with startup display selection

Host 12 accepted the ordinary x86-64 package. The game source was qualified
at b63a32f896a3dd8b9c00e6bf05b3751554fb891a. The local main commit is
8b1414a090f573a2336778212fb6b5a43042e9a4, based on published
f63d51fe94b0e204ba61bf298d14c7691a2053bf. The shared checkout's initial
pull stopped at an existing unstaged Vulkan document edit and seven local
commits. The release work used a separate sparse main checkout tracking the
read-only origin. The final rebase incorporated the concurrent Mac publication
journal entry. The packager test passed before and after that rebase, and
reassembly reproduced the archive bytes.

## Release material

* source.bundle carries one main commit and requires its public parent.
* tower-vulkan-window-b63a32f8-linux-x64.tar.gz is the exact public payload.
  Its size is 1,297,271 bytes and its SHA-256 is
  354c643e1d54e42ab975ca7714516b5ae345701dff1c3ab9bd70a8326769d174.
* release.patch is the single Pages text patch. It updates downloads/index.html
  and deployment-manifest.json from published Pages 27996e7b0a74600fcf0006b01be05a20aa4571a6.
  Place the supplied archive at downloads/tower-vulkan-window-b63a32f8-linux-x64.tar.gz
  in the same release. The review applied the patch with git apply --cached
  to a temporary index based on that Pages tree, inserted the package blob
  from the source commit, and inspected the resulting tree. Its three changed
  paths are in pages-tree-delta.txt. Unrelated asset hashes and all prior
  provenance entries compared equal. The index page digest is
  03e2bae33ad8fd88e524a1a71fd333fd789af036ab5408d5163be79cc332587e.
* journal.md holds the committed qualification entry. input-manifest.json and
  input-*-verify.log record the sealed inputs. The producer/ excerpts belong
  to the earlier source qualification. The other desktop logs are new.
* During integration keep the manifest's packagingCommit reachable from
  published main. If the release commit is rebased, use the accepted commit
  for that field. Apply the download changes to the manager's current Pages
  tree, preserving concurrent receipts. The manager owns atomic publication,
  checks of the served URL, bytes and manifest, and the Jenkins revision.

## Verification

Run sha256sum -c SHA256SUMS in the evidence directory and git bundle verify
/path/to/source.bundle in a repository containing the parent. From the source
commit use the recipe in scaffolding/examples/linux_window/README.md. Verify
the two input receipts, extract their indexed files and run sha256sum -c
SHA256SUMS in each extraction. Run the release recipe using the first packet's
bin/game and the second packet's reviewed listing-only package. The original
recipe was also run on host 12 against its pinned 5824adeb archive and the
listing-only executable. Both sets of trials reproduced their release bytes.
The first attempt to collect assembly timings found no /usr/bin/time. The
completed measurements used the privately extracted Debian GNU time binary.

    tar -xf tower-vulkan-window-b63a32f8-linux-x64.tar.gz
    mv tower-vulkan-window 'Relocated castle'
    (cd 'Relocated castle' && sha256sum -c SHA256SUMS)
    cmp 'Relocated castle/tower_vulkan_window' /path/to/producer/bin/game

package-x11.sh records the independent Linux launch, display selection,
root pixel and runtime-identity commands. It starts a private TigerVNC session
and Openbox. Its paths to Debian system libraries and capture tools are for
host 12. Launches used the absolute relocated open entry from /. The X11 list
and all three color pairs matched the producer's retained hardware reference.
The effective default window was 720×450. The complete checked two-output
Sway and instrumented ASan/LSan and TSan evidence is in the first sealed
receipt. The physical panel and newly hosted bytes remain unverified by this
worker. No GPU performance inference was made. build-packaging-check.sh and
rebased-packaging.log cover the existing asset-copy and SHA-256 fixture.
