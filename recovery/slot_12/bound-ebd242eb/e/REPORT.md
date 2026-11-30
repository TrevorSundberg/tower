# Apple silicon bound vertex handoff

Assignment ebd242eb-a12d-46eb-89fd-b2ae19608768, Linux x64 host 12.
Source d8285a9b2fa06d3f07e8e12ad1f21d0f7e1fc889, bundle prerequisite
08645479765724a3cd8a6af93f3ec33a1355237a. The manager owns publication
and native dispatch. The reconciled source reproduced the package,
arm64 runtime and arm64 observer byte for byte.

Candidate tar SHA-256 7bf79ea13a9ccac00078496f19c9fd729b138a9ab0df8e4bee72804cee51f752.
Universal executable SHA-256 767d33a686d3fa825450507d12df045af651a446ce2cc625e4df60f0c0e8169d.
macho.log identifies both independently thinned MH_EXECUTE headers.
members.sha256 indexes the signed libraries, ICD and all app files.
source-inputs.sha256 and shaders.log identify the Tower sources and SPIR-V.
The current signed release and standing transitions workflow retain their
original published identities.

## Receive

On a clone with the prerequisite commit, verify the bounded bundle.

```bash
(cd "$PACKET" && shasum -a 256 -c SHA256SUMS)
git bundle verify "$PACKET/source.bundle"
git fetch "$PACKET/source.bundle" refs/heads/main
git diff --stat FETCH_HEAD^ FETCH_HEAD
```

After manager integration and normal atomic publication, run the existing manual
workflow. This option builds its transport from published main and selects the
Apple silicon runner.

```bash
gh workflow run macos_window.yml --repo TrevorSundberg/tower --ref main -f bound_vertex=true
```

Alternatively, on a logged-in arm64 Mac at the exact supplied source,
use the extracted evidence directory as PACKET. Screen recording, event
posting, an unobscured main display and Xcode command line tools are required.
The script verifies and extracts the package and links the observer.

```bash
PATH="$(brew --prefix coreutils)/bin:$PATH" \
  scaffolding/examples/macos_window/check_bound_vertex.sh "$PACKET" "$PWD/mac-bound-report"
```

## Evidence boundary

Both SPIR-V digests, the signed-color refusal, generated-draw resources,
original-size CPU images and an independent 192×96 swapped raster passed.
The 24-byte position and color inputs and the post-swap color words are
included. The Linux synthetic receipt checks refused altered bytes, equal
handles, three vertices and a missing bind. ASan covered the CPU oracle and
receipt reader. Host and package timing are in host.txt and the two build-time
files. No Mac render timing or physical display measurement was taken.

Zero native Mac desktop captures were available on this worker. Native
acceptance requires original.png, swapped.png and resized.png with their
ICC tags, actual output scale and backing extents, device/queue, loaded
libraries, one C press, a stable window ID, the completed generated-draw
control and a drained entry trace. The comparator checks every client RGB
pixel. Attachment alpha and physical-panel scanout need separate evidence.
Return the native report and run URL for verification. The worker has a
read-only push URL and no authenticated GitHub CLI session.
