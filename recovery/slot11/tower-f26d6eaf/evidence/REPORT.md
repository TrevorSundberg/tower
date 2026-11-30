# Host 11 handoff for the repaired Cocoa window

The attached incremental Git bundle has one local main commit. See commit.log
for the candidate and its published parent. Integrate the reviewed commit
through the rendering manager's normal atomic main and Pages push. The
workflow path change triggers the existing macOS 15 arm64 transitions job.
The worker has read-only repository access and Linux x86-64. The repaired
game's standing native result and its result artifact ID are pending.

## Inputs and checks

* Package job 141479665859 in run 46305463011. package-artifact.json
  identifies the ZIP. local-checks.log records computed ZIP, inner archive,
  executable and named shader hashes plus source and observer comparisons.
  transport-receipt contains the package's original provenance files.
* geometry-receipt contains files from arm64 artifact 15327698749. The raw
  Apple tools transcript records the strict seal and universal slices on
  this executable. The package, seal and geometry evidence predate this
  candidate. The separate fence failure is recorded in geometry-job.json.
* control-15333498531.zip is the original failure artifact from job
  141527132967 in run 46320463415, with the original PNGs, event streams,
  observer inputs and seal. Verify the ZIP against control-artifacts.json,
  then run sha256sum -c SHA256SUMS in its extracted root. Its five observer
  inputs and its workflow after package verification match the candidate.
  control-verdicts.txt gives the geometry, color and repeat observations.
* The standing workflow also replays artifact 15325315236 from run
  46298115348. Its wrong-color, wrong-profile and missing-repeat rejections
  are required. Both input artifacts were available at worker verification.

## Required native result

Use the transitions job for the published commit, workflow
.github/workflows/macos_transitions.yml. Retrieve its
arm64-interactive-window-restoration report and verify its GitHub ZIP
digest, member manifest, observer revision and app-artifact.json. Each
style must exit 0 (including game and observer), return to its original
client, drawable, frame and display, log the modified Return repeat and
a subsequent fullscreen presentation, and pass both colors in each of
the five phases. Record the adapter UUID, driver, control log and job and
artifact IDs. No package build or dispatch of another workflow is needed.

The native reproduction commands are in the candidate's macOS window
README. This is a workflow-input change. There are no runtime timings.
