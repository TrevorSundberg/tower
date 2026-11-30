# Host 11 WebGPU flat-u32 package handoff

The clean Pages receiver accepted deploy.bundle on 40328040 and reproduced
the site archive digest. The clean source receiver accepted source-journal.bundle
on be918f39 with the public 3c2033db prerequisite in its object store.
Both receivers passed full fsck. The source tip includes the original build
commit and current canonical main. The rendering manager owns publication.

journal-entry.md records commands, source identities, results and limitations.
The bundle prerequisites and tips are in pages-seal.log and source-receiver.log.
final-public-refs.txt records the last observed canonical refs. SHA256SUMS
covers the evidence and both bundles.

The ordinary compiler build used the sdk-run wrapper, the checked-in bootstrap
and the flags in native.time and native-resume.time. Each packaging tool used
build-bootstrap.sh --tools in a separate build directory. package-host.log
records successful bootstrap packaging on the outer Debian host with
LLVM_CONFIG and LD_LIBRARY_PATH supplied by its LLVM 19 SDK. The LLVM license
at the frozen gitlink matched the bootstrap copy. new-development.json contains
the command, payload and source hashes. The download tar used development.json
and linux-x64 as top-level members, GNU tar flags --sort=name --mtime=@0
--owner=0 --group=0 --numeric-owner --mode=u=rwX,go=rX and gzip.

The shader verification used a clean extraction in a path containing a space.
installed.sh and rejections.sh invoked its driver. The first control comparison
expected WebGPU's provider path in a Vulkan diagnostic. The completed comparison
checks each profile's actual diagnostic. The first rejection harness run lacked
spirv-as in PATH. The 56 stock refusals are logged in rejections. The restricted
development-package verifier observed its expected missing Clang. inputs holds
the retained producer GPU records, checksums and original scoped review bundle.

The Tower adapter collect_project.tower uses compiler_project_sources and
compiler_project_json_file from the checkout. Its first build tried an
unsupported link option. Building a library object and using --link-executable
with guest-host-library.o produced the collector. It read 809 rows. The JSON
transport indexed those rows by path and replaced matching rows in the
parent's files array. project-rows.tsv covers the entire ordered project,
including source files retained from dependency collection and generated rows.
The project packager fields inherited from the parent identify the recipes.
projectDelivery records the new collector. units.sh and closure.sh record
the ordinary compiler invocations and source comparisons. The additional
threaded transport uses the imports selected by cmake/TowerWorkHost.cmake.
The public delta was checked against the source dependencies of all these units.

assemble.sh and receive-pages.sh specify the archive hashing convention. The
stock loopback verifier used Playwright 1.65.1 and Chromium headless shell
159.0.8154.6 with Node 24.22.3. loopback contains its report and outputs.
Both downloaded Linux x64 guests ran directly and printed 5, 84 and 42.

A final rebase replayed the local merge into a linear history with the same
tree. The isolated checkout retained the replay under a local ref and restored
the merge to preserve frozen-source ancestry. The fast-forward-only pull
confirmed current public main. An initial deeper source receiver fetch
encountered an unavailable historical blob in the host's partial clone.
Fetching both named public prerequisite snapshots separately provided their
complete trees. receive-source.sh records the independent checks.
