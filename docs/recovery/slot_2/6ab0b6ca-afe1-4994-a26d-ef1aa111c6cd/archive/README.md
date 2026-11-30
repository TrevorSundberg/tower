# Tower browser bound vertex execution

Assignment 6ab0b6ca-afe1-4994-a26d-ef1aa111c6cd, host 2. From the extracted
archive run sha256sum --strict -c SHA256SUMS. The review head,
implementation commit and required upstream main commit are in revisions.txt
in that order. Verify source.bundle with git bundle verify, then fetch
refs/heads/rendering/browser-bound-vertex from the bundle. The separate
registered/source.bundle is the incoming b24818ca shader/compiler review
head at 6626191d. See evidence/input-manifest.json for its independent
receipt and replay.md for the exact build and headed browser invocation.

The complete reconciled run is in evidence/reconciled. In each of full and
incomplete, readback.rgba8unorm is the mapped pair in device format and
readback.rgba is the decoded pair. Each .png is the browser viewport;
.desktop.png is the entire TigerVNC desktop. The .rgba crops cover every
pixel of the canvas. Geometry records include the measured viewport
origin. Trace and presented JSON record the actual pipeline modules,
vertex buffers, draws, copies, queue completion and map. The pipeline
refusal in full/unsigned-format.json is an intentional validation control.
The independent CPU frames are evidence/original.rgba and swapped.rgba.
The retained native failure is evidence/native-incomplete.rgba.

Reconciled positive pair SHA-256 be7e22ebe5c98f679e6ad235ae1f6dd225c9e473488b2cc0df87c9f720b92b08
Reconciled negative pair SHA-256 214bdd6c83971049d2cfc5e1e5fbc79a3b47bd5ae0841226439094376998d0c4
Frame 1 of the control differs from the positive at 192 texels, first
(55,12), expected c5 0b 39 ff and observed 11 9b f5 ff.

site contains the exact served files. offline contains the pinned Naga
package. evidence/prepare.sh and prepare.log record verification of the
documented rebuild using the incoming packet. Host packages and versions
are in host.log and offline/download.log. The private X11 server used
Xtigervnc :178 -geometry 1024x768 -depth 24 -nolisten tcp -rfbport -1
-localhost with local Xauthority, and Openbox. Raw logs include desktop
service availability diagnostics. Attempt 1 failed dependency resolution,
attempt 2 failed the CDP window lookup, and attempt 3 caught the difference
between viewport and desktop height. Attempt 4 passed the pixel checks.
The final, timed repeat and reconciled runs include the unsigned format
control. replay.time measures one full fresh-profile harness invocation.
The GPU path used a single browser and no software adapter.

sanitizers under evidence contains the instrumented standalone Tower CPU
fixture and link maps. The combined-command run invoked clang -O1
-fsanitize on already-instrumented IR. The corrected invocation compiled
checked.ll with clang -O1 -c and supplied -fsanitize only at link against
the verified frozen/runtime.o and libatomic. Address and thread outputs
matched all four ordinary fixture files. Instrumentation covered the CPU
helper only. Physical scanout, sanitizer-instrumented browser/driver and
other browser/backend configurations are open.
