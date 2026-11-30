# Native Windows route, assignment efa21b7f, host 4

A single local commit 3ead9fbf90475b20d1191643050147cf286d0b3e over
3169e0308376ad95368b65da28032c8aa0d74a9d contains the workflow, PowerShell
host boundary, exact 17-member ZIP, command and project journal. The worker
did not publish or dispatch CI. A dry Git merge-tree against public main
e21b2c0a084cca3279452eeefb02bed03f61bec3 was clean. It retained the same
workflow, checker and ZIP and one copy of the journal entry.

From the extracted evidence directory, verify the manifest with
`sha256sum --quiet -c SHA256SUMS`. In a Tower checkout containing the base,
run `git bundle verify /path/to/source.bundle`. The bundle ref is
refs/heads/rendering/native-win64-generated-draw. The generated-draw-win64.zip
member is byte-identical to the committed docs/evidence/generated-draw-win64.zip.
The producer's complete archive hashes to
702197107d3e5b5122f363d6c2016da9f56a03bdcd412d1e667e67dd901e933a.
The sealed ZIP hashes to
1066318e84bd22f7ed93372cd7e6b132bfee524fddb8555088fa92e8b2a87734.

The manager can trigger the normal path-filtered check by integrating this
commit or use manual dispatch once published. For direct execution on an
existing Windows x64 desktop, from the project root in PowerShell 7 run

```powershell
./scaffolding/examples/vulkan_generated_draw/check_native.ps1 -Adapter 0 -Report windows-report
```

Use a fresh report path each time. Pass -DeviceUuid when targeting a known
device. Acceptance requires a successful native SDL/Win32 Vulkan application,
all 12 ordered fenced presents and CPU packet/pixel checks, the two observed
swapchain extents, loader and SDL identity, and the selected vendor GPU/driver
matched to Windows display inventory. Review runner hardware and session
identity before claiming physical WDDM qualification. The Windows report
retains both process statuses and the original diagnostic if the installed
driver or display cannot run the window. There is no retry on a different
driver. The host-4 worker had no native Windows session. The tooling CI
receipt in this archive identifies a prior windows-2022 MSVC run. It did
not exercise this PE.

## Controls actually run

wine/ is selected original 06213fec evidence. The original package source is
9a370c5a546fd163319a29d7677a70f8e557eb00. The original explicit run and
public source identified in the packet were checked. The source hashes cover
three shaders, the fixture, window recorder, and the earlier 3dd5f11f guard
control's rows and oracle. The 11,372,952-byte wine/frames.bin has 12 headers,
12 complete guarded packets, and 2,842,338 pixels over both extents.

On host 4, git archive from the checkout root selected the 9a370c5a grammar,
scaffolding/library, and scaffolding/examples/vulkan_generated_draw/check_frames.tower.
checker-build.log records the Tower, LLVM and linker commands. The bootstrap
and host runtime checksums are identical on the pinned implementation and at
the assignment base. From the extracted ZIP cwd, the rebuilt Linux check_frames
ran against wine/frames.bin. linux-check.stdout is the complete result and
agrees byte-for-byte with the original checker lines normalized to LF. Separate
copies with one byte set to zero at offsets 7777816 and 11372951 returned 1.
Their logs locate the altered guard and the altered alpha at the final pixel.

Actionlint 1.7.7 and PowerShell 7.4.19 checked the workflow and script.
The unmodified native entry rejected Linux. transport-controls.ps1 exercises
the host transport on Linux using synthetic OS observations, intercepted child
launches, the retained Wine output and Linux status children. Do not use its
synthetic observations as Windows or hardware evidence. To replay, from the
checkout root extract this evidence under build/win64-route/evidence, create
build/win64-route/control, and in separate fresh pwsh processes run

```sh
for c in positive wrong-uuid software wrong-display other-driver missing-frame both-failed checker-failed wrong-zip timeout; do
    pwsh -NoProfile -File build/win64-route/evidence/transport-controls.ps1 "$c" || exit 1
done
```

transport-controls-initial.log records the failed first control. The corrected
outcomes are in transport-controls.log. The timeout case uses /bin/sleep and
the production process timeout function. Windows module sampling, DxDiag XML
collection, Win32 startup and presentation await the live run. There was no
renderer or shader change and no performance comparison.
