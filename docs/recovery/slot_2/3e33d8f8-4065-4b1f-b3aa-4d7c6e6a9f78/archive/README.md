# Apple silicon display listing qualification handoff

Assignment 3e33d8f8-4065-4b1f-b3aa-4d7c6e6a9f78. The app is from release
a4586805f2574d8410c9ad5fda48f6c2287c2f05. The compiler is from
dcd640ac37b163d1839406129ef1766ec4d32d09. The exact worker commit and
parent are in check-source.txt and parent-source.txt. The commit bundle
requires its published parent. The patch also contains the project journal.
The manager owns publication. Host 2's origin push URL is read-only.

## Cross-build result

Two separate output directories reproduced the 6,373,626-byte ordinary
universal archive, SHA-256 b561ce0cebdbda65f76bc2762782b185afc8523d5d0abf5a08536c9b73dcf837.
The executable is 1af05eb233928fd2579120c6e2d8bd48932caa99e2f74089a8d705a678354b9f.
Both signed code directories identify org.tower.sample.vulkanwindow.
Both contain the Info.plist and CodeResources hashes. rcodesign verify
reported missing CMS values on the ad-hoc signatures. Preserve Apple's
codesign result when running on the Mac. build.log, sdk.log, repeat.log,
cross-identity.log, signature-info.yml, the input hashes and transport/
record the commands and outputs. The first bootstrap probe lacked spirv-as.
The completed builds both used the workflow's rebuilt compiler and the verified
Debian SPIRV-Tools. The full build is independent of that initial probe.

## Direct native replay

From a fresh extraction of this packet in a logged-in arm64 Mac session
with Xcode command-line tools and GNU coreutils available, run these
commands from the packet directory. The helper checks the receipt, seal and
executable before invoking the app by absolute path from display-report/launch.

```bash
shasum -a 256 -c SHA256SUMS
(cd transport && shasum -a 256 -c archive.sha256 && tar xzf Tower-Shader-Window-macOS-universal.tar.gz)
PATH="$(brew --prefix coreutils)/bin:$PATH" checks/check_display_modes.sh transport display-report
```

The source patch also supports the repository's macos_window.yml package
and native jobs. For a release-specific run after integration the optional
workflow input display_modes_revision takes the full app commit above.
Retain display-report/ even on failure. app.exit, app.stdout, sdl.stdout and
lldb.log cover the listing. exclusive/selected.txt, exclusive/granted/,
exclusive/cleanup.log and exclusive/original.plist cover selection,
platform errors, granted state and restoration. The live observer uses
adapter 0 and compares both displayed colors, geometry and mode through
Cocoa, SDL and CoreGraphics. The application's stdout names the Vulkan
adapter and driver. A needed repair or unexpected process failure fails the check.

## Linux rehearsal and limits

rehearsal/ contains a Linux link of the release's generated bundle entry,
the independent reader and the debugger checks. Only libSDL3.so.0 and its
matching manifest entry were used from the published Linux sample archive.
The old Mac prebuilt game was never fetched or executed. On X11 all 13
rows and the current/desktop pairs matched, with five resolved startup
probes reporting zero hits and a draw control hitting SDL_CreateWindow.
On dummy, raw SDL unknown refresh was 0/1 and the application printed
0 0. The native check compares exact raw pairs. The first Linux address
sanitizer run used the short LLVM target triple and faulted on shadow
memory. With the full Linux triple both instrumented X11 inventory runs
exited 0 and matched. The native field printer had UBSan coverage.
Vendor SDL and the Darwin application were outside those passes.

At handoff, host 2 was Linux x86-64, had no Apple silicon console or Xcode,
and the public workflow query for this release returned zero runs. There
is no native Mac exit, timing, startup trace, grant, restoration, refusal,
adapter observation or physical-display result in this packet.
