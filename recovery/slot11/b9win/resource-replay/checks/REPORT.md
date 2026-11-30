# Candidate resource reconstruction on host 11

The 3,495-byte patch (SHA-256
1e61fb69d234518d7389f8521c0838dc767ca4a5997f0cafc04b1c6c846fa6ad)
applied with GNU patch 2.7.6, -p1 and zero fuzz from linux/bin/share in
a scratch extraction of the original 7595ed75 Windows ZIP. Nine LLVM
runtime files changed at their first-line ModuleID comments. The 59-file
ordered manifest hashes to
02571d2c909b278f4d625c39675f65444e52bbf8100d170a9593fb2970b3fbf7.
All 59 files were individually compared by content against both the
8b288e80 candidate tree and the Win64 demo ZIP used in the accepted run.
The newly supplied towerc and guest-host-library.o were identical to both
copies and were installed into the scratch compiler directory.

Jobs 1 and 4 rebuilt the pushed fragment using that compiler and the
7595ed75 ZIP's Linux SPIR-V tools. Both outputs passed spirv-val for
Vulkan 1.1 and matched all 876 bytes of the module extracted from the
640-frame Quadro RTX 6000 Wine capture. SHA-256 is
419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70.

The rendering manager identifies 33910a4a as driver integration and
1b62f167 as desktop integration. The tested compiler implementation
and worker documentary tip remain 1ca69bf4 and a7d3db5d. This follow-up
verifies resource and emitted-module identity. The original GPU run
supplies the presentation and timing evidence. The original Windows ZIP,
qualified demo ZIP and deposited evidence archive retain their recorded
hashes. replay.sh and replay.log record inputs, commands and comparisons.
