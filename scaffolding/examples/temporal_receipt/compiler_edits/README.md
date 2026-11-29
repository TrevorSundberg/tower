# Edit a running compiler's inputs

This Linux x86-64 example keeps the Tower compiler process alive while you edit three real source files. Each successful save links and runs a new native executable. The compiler prints its own work counters and the guest prints the fare. You can observe the same fare twice even when the compiler took two different paths.

In the unpacked example, run the commands below with Bash, glibc, LLVM 19 and its native linker installed. In a repository build, pass the opt-in `tower-retained-units` executable, its Tower resource directory and the Linux x86-64 runtime object as the first three arguments.

```sh
sha256sum -c SHA256SUMS
bash run.sh ./tower-retained-units ./resources ./runtime.o
```

Press Enter to submit the current files. Keep that terminal open and edit the sources from another terminal or editor. Wait for the reply before starting the next edit. EOF closes the session. Launch the same command with a fourth argument of `direct` to compile each snapshot with fresh frontend owners. You can keep one terminal in each mode and submit the same saved files to both.

| Change | What to look for in retained mode |
| --- | --- |
| Submit the original files, then press Enter again | Both runs print `6`. On the second run both units report zero checks, backend lowers and object emissions. In direct mode both units perform all three again. |
| In `price.tower`, rename the parameter and its use | The caller skips checking and emission. The price unit is checked. This client also emits its object for the rename. The fare is still `6`. |
| Change the multiplier in `price.tower` from 3 to 5 | Only the price unit needs checking and emission. The fresh guest prints `10`. |
| In `formula.tower`, change `(passengers + 3) / 4` to `(passengers + 2) / 3` | The caller's imported function changed. The caller goes through the compiler, the price unit skips it, and the guest prints `15`. |
| Refer to a missing variable in the price calculation | The compiler reports the source location. The controller launches no guest. Fix the reference and submit again in the same process. |
| Add a comment above the price function | The compiler checks the unit and compares its lowered LLVM text. For this edit it reports `equal_ir=1` and `emits=0`. The fresh guest still prints `15`. |

Unit 0 owns `main.tower` and its imports, including `formula.tower`. Unit 1 owns `price.tower`. The `checks`, `backend_lowers` and `emits` fields count compiler operations. `writes` includes writing previously retained products back to the output directory. The client records file bytes, retains unit results and compares LLVM input before machine emission. Its reuse applies at those boundaries. This example uses ordinary imports. The running guest in the [fare meter](../README.md) demonstrates finer-grained replay inside an application.
