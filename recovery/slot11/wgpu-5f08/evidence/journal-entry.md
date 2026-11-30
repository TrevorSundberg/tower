
### WebGPU flat-u32 Linux download and editable compiler on Pages parent 40328040

Rendering assignment 5f08acd2-ded0-41c3-8df5-c6012cad095f accepted the
12,754-byte review bundle from 2e4d5142. Its SHA-256 was
`1909149b4dad11a1fcf4fc2be6232c105853e1297303e1482d83a43d50d529c3`.
The prerequisite was public 3c2033db. Commit
`ebbb027007966e3e35e8e8374d87166113d0c931`, tree
`a2ae3f4825c1d700aba7d2631aff6adf858425d5`, contains implementation
c8ae5536. At intake public main was e21b2c0a. A pull in the host checkout
conflicted with unrelated unpublished work. Aborting restored a26bba27.
The build and integration used isolated local main checkouts. Integration
c3c7e5f7 includes public be918f39 and the exact frozen build commit.
Across that merge all 440 native source dependencies, 414 browser source
dependencies, editable source collection and sample input checksums matched.

Host 11 ran Debian 12 x86-64, LLVM 19.1.7 and the checked-in 7430bdb3
bootstrap on a Xeon E5-2699 v4 with 88 logical CPUs and a 10.56-CPU
quota. The build command was `bash playground/scripts/build-native.sh
-DTOWER_COMPILER_JOBS=1 -DCMAKE_SKIP_RPATH=ON`. With four Ninja lanes
the template build object command exited unsuccessfully under PRoot
without a diagnostic. After the jobs drained, the one-lane resume
completed in 97.78 seconds wall, 96.93 seconds CPU, at 788,060 KiB peak
RSS. The failed invocation used 31.84 seconds wall. These are package
qualification costs. Tower's package_bootstrap produced 68 verified
payloads and hashes of 2,893 frozen source files. Packaging ran on the
outer Debian host with the same LLVM SDK after the PRoot userland lacked
ldd. Its Linux development archive has SHA-256
`3f447dd8bd9e3d1f1d23fbbbee22124c8aee105f38c69d7a7e662f877b668c04`.
The unstripped driver has SHA-256
`a7c2e7f1c1bc66fbaa12f894ccdff6d6e0655742a262e62428a3cb2b99155bb8`.
Stripping both the producer and delivery executables yielded
`8b8225ac47b7e3e297ab76f59b04843f39a3db8a8695f34613456935914d18be`.
The nine generated LLVM runtime texts differed only in their ModuleID
build paths. The relocation verifier passed its development checks and
observed the expected missing Clang in the restricted run.

Both profiles compiled eight shader cases at one and four jobs from a
fresh extraction. All 32 modules passed spirv-val and matched the input
receipt. The two checked-in WebGPU stages reproduced exactly, vertex
`f2bf0935214c8874421e6aa64d38e70af94449caf2c54e2002d2c6c53dd0d17b`
and fragment
`cd6708d5765719ac37ee7e2b838c243b1fc0ac23f5c6f453481e686059b6e447`.
The extracted fafc398a predecessor reproduced the Vulkan modules and
refused both WebGPU flat stages. Imported alias depfiles named the entry
and provider. Rejected local-address and signed-pointer cases preserved
both files. WebGPU named the provider at 3:1. Vulkan returned its
existing entry diagnostic. The stock fragment checker passed 14 refusals
per profile and width. Its first scratch run lacked spirv-as in PATH.
The producer's recorded Quadro RTX 6000 run with NVIDIA 615.71.10 supplies
the completion and pixel evidence. Both consumed WGSL files matched the
checkout. This release run exercised packaging and browser deployment.

The Tower project collector used the frozen compiler_project_sources and
compiler_project_json_file functions. Of 857 ordered project rows, all
831 source rows matched the checkout and all 26 generated rows matched
the parent. Only backend/spirv_compute.tower and host/driver_spirv.tower
changed. The frozen bootstrap compiled the 25 packaged units plus the
WASI threaded transport and emitted their depfiles. The 414 source paths
had zero intersection with the changed paths since the retained reactors
at 317f03fa. The four raw and deployed reactor hashes, all link recipes,
11 support assets, standalone builtins and all historical downloads
checked against their owners or retained parent. Installer mode and pin
fb0f85de were preserved. The new manifest retains the parent's complete
provenance and publication receipt. Its SHA-256 is
`78506be885de8ceb7e1a849704fa9c1720b417357c835c69c529f9bf0c057cf2`.

Pages commit `510097cc6e4c995900a92b10caa3b98828374617`, tree
`ac5e1871c558f074b74f6145646780132e308b3f`, directly extends
`40328040ac6ad2c7c7b6e4cb5830401c816122ae`. On this output
`npm run test:deployment` verified 131 loopback asset responses. Desktop
Chromium and Pixel 7 emulation each returned 42 with zero page errors.
Real Linux selected Wasm and Linux x64. Both downloaded x64 programs
printed 5, 84 and 42. The run used 97.33 seconds wall, 55.55 seconds
CPU and 287,308 KiB peak process RSS. A fresh receiver fetched the Pages
parent alone, applied the 2,305,522-byte deploy.bundle, passed full fsck
and reproduced the site archive SHA-256
`27c2cde290fa584019a120598c7d1e7bc1522a79b3a86cc09e8a2806fdde58d0`.
The bounded deployment bundle SHA-256 is
`6b9779770d7167e56abf38f3aee9f2bc4c9d25ca52b11b210889fd1eb4c9fbb9`.
The rendering manager owns atomic publication, hosted verification and
the subsequent Jenkins check.
