# Configured imports on Tower

Linux x64 bootstrap 3d875564fd7545cb4bb8e2f0777f220b8020127172b4c20dc38a5961bdaf9d35, Tower 70a11a459bfa92ae8962f98b4d3ac547bcc3e836, LLVM 19.1.7, one compile worker. Stock checks two differently configured request entities referring to the same source function. Both ECS insertion orders print the browser policy. Reverse exchanges only the order of the desktop and browser imports. Edited changes only browser.tower from WholeProgram to Ordinary. Clean repeats that edit in a fresh directory. Repaired restores stock after building the edit. Wrong selects a desktop provider in the browser importer and exits 1 before printing. See results.tsv.

From an arm directory with the Linux Tower bootstrap directory in TOWER_SDK and LLVM 19 on PATH, run the following on x86-64 GNU/Linux. CRT1 is the target's crt1.o; LIB64 holds libc.so.6 and libm.so.6.

    R="$TOWER_SDK/share/tower"
    "$TOWER_SDK/towerc" entry.tower --foundation "$R/foundation.tower" --bedrock "$R/bedrock.tower" --jobs 1 --target x86_64-pc-linux-gnu --emit llvm-optimized -o request.ll
    clang -O2 -ffunction-sections -fdata-sections -c request.ll -o request.o
    clang -O2 -ffunction-sections -fdata-sections -c "$R/runtime-host-linux-x64.ll" -o host.o
    ld.lld --gc-sections -dynamic-linker /lib64/ld-linux-x86-64.so.2 -o observed "$CRT1" request.o host.o "$R/script-linux-x64.a" "$LIB64/libm.so.6" "$LIB64/libc.so.6"
    ./observed

Next Compiler integration: make the actual retained compilation request consume these typed properties at the configured import. Compare the updated request with a clean build and show temporal instruction and dependency records for the affected consumer and the independent importer. Here the compile-time constructor supplies data; the running Tower example stores and reads it. The temporal setting is an observed value and the example uses the current return-first function type.
