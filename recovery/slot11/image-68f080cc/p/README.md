# Slot 11 image-create SDK baseline

Job 68f080cc-b791-465e-89cf-77c50607a0fb. See commits.txt, revision.txt,
refs.txt and published-refs.txt for the source identities. The bundle contains
three local commits above the verified ten-export release. Its named ref and
HEAD resolve to the same tip. The contract is the original Draw 852d5de3
record from Tower a6ddd459. This packet contains no portable implementation.

On the assigned Linux NVIDIA host, extract the packet to a fresh directory and
run the following commands. PREPARED_SDK is the retained Debian SDK tree
matching packages.txt. TOWER_READER is an authorized Tower git reader
containing 4bcb7244 and a6ddd459. D must be a fresh absolute directory.

    sha256sum --quiet -c SHA256SUMS
    D=/tmp/image-control-replay PREPARED_SDK=/tmp/finish-cce07bd9/sdk TOWER_READER=https://github.com/TrevorSundberg/tower bash replay.sh

inputs.sha256 identifies the retained five-shape COFF, ten-entry products,
original capture and verifiers. Their provenance is the slot 11 packet
01f5b8d5-c2f6-4a88-b80c-a248fd127cea. arm-source.sha256 and source-blobs.txt
pin both call arms and their observation code. products.sha256 verifies the
reproduced PEs, objects, double and release pair. The exact commands are in
scripts/ and each results/original/ phase log. The recording loader forwards
the other imports to Wine in the injected-failure run. Hardware success uses
Wine's builtin Vulkan loader. Both runs use the unchanged graphics DLL.
Host, allocation scope, timings, hardware coverage and limitations are
recorded in the journal at the bundle tip. The .time files hold elapsed/user/
system seconds, peak process RSS KiB and exit. The results directory retains
stdout, stderr and exit statuses including sanitizer startup failures.

products/capture-client.exe and record-client.exe are external importers
linked with import-contract/expected.lib. That library was generated solely
from the import description. Neither PE has run against an ordinal-11 DLL.
The sole missing symbol in the real ten-export link appears in pending.link.
The first hardware lane uses products/gpu-raw.exe. To inspect its original
capture, run gzip -dc products/observed.raw.gz into a file and pass its path
to inputs/verify_capture. The raw file has 27,542,768 bytes and SHA-256
5b950be5050057096468fe29f087c5a3a5186d8de1910b174f5ba233ba44c811.

After provider delivery, compile image_client.c with the reviewed header
and compare to products/image_client.obj. Rebuild the real import library,
link the PE with the same frozen caller and fixture objects and exercise it
in the recording, device, fault, compatibility and timing lanes.

The pre-existing shared checkout is a partial clone. Its local upload-pack
refused a missing promisor object on the first clean replay. The archived
diagnostic is results/local-reader-failure.log. Use the authorized upstream
reader for the two pinned base commits.
