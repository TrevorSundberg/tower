## Restore the candidate on Linux x64

The bounded Git bundle in this packet requires the published Tower main commit
a580e70af42e67d5309c4121737fa9e21652a9dd. In an isolated local clone on
main at that revision, run the following with PACKET pointing to the extracted
e directory. No network push or bootstrap replacement is part of the replay.

```bash
(cd "$PACKET" && sha256sum -c --quiet SHA256SUMS)
git bundle verify "$PACKET/source.bundle"
git fetch "$PACKET/source.bundle" main
git merge --ff-only FETCH_HEAD
git diff --exit-code a580e70a HEAD -- bootstrap todo.txt
bash playground/scripts/build-native.sh
```

The documented Ubuntu 24.04 / LLVM 19 build environment is described in
bootstrap/README.md. On slot 11 the same build-native script ran against the
publicly pinned compiler in a user-owned Debian 12 LLVM 19.1.7 SDK (PRoot),
with LC_ALL=C, one outer job and one worker per child. final-build.log contains
all 51 successful actions in the clean cache. The host preparation package
paths and SHA-256 hashes are in packages.urls and build-sdk.sha256. The early
configure and concurrent build failures are retained in the other build logs.

## Replay from the distributed development binary

Set PACKET to an absolute path. Expose system LLVM 19.1 and Debian
spirv-tools 2023.1-2 (or supply the qualified tool executables on PATH).
This quick check needs only the unpacked packet and those external libraries
and tools. Run from a new directory.

```bash
(cd "$PACKET/dev" && sha256sum -c --quiet ../dev.sha256)
work=$(mktemp -d)
cd "$work"
"$PACKET/dev/towerc" "$PACKET/transforms.tower" --target vulkan1.1 --entry mix_word -o mix.spv
cmp mix.spv "$PACKET/mix.spv"
spirv-val --target-env vulkan1.1 mix.spv
"$PACKET/check_driver" "$PACKET/dev/towerc" "$PACKET/transforms.tower" "$(command -v spirv-val)"
"$PACKET/dev/towerc" "$PACKET/transforms.tower" --library -o transforms.o
```

The independent GPU oracle and driver executable come from the producer
archive with SHA-256 e2a76811fd34ae576748396aefd784aa700d300bb0f5b82aac428db422283877.
Extract that archive into pre under the scratch directory D. Its own e/SHA256SUMS
covers the Vulkan provider and CPU, shader and device readback references.
The comparison scripts record the exact host-11 layout. host-env.sh accepts
D and SDK overrides. accept.sh expects D/src, D/client, D/installed compiler,
and D/final-native/guest-host-library.o. Its --sysroot points to D/sdk, the
Linux target sysroot. reject.sh, stress.sh and invalidate.sh use private
work directories under D/client. Start with an empty D/client when replaying.
Use a real configured Vulkan device with the SDK loader and validation layer.
A single dispatch can also be replayed directly.

```bash
hex=$(od -An -v -tx1 "$PACKET/mix.cpu" | tr -d ' \n')
digest=$(sha256sum mix.spv | cut -d' ' -f1)
"$D/pre/e/bin/dispatch_words" mix.spv "$digest" "$hex"
```
