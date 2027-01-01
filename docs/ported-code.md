# Code from other projects

Above every routine that we ported stands where it comes from, one line for each source:

```tower
// Upstream: llvm@23.1.8 compiler-rt/lib/tsan/rtl/tsan_rtl_access.cpp ContainsSameAccess adapted
//   Differs: FastTrack compares one variable, and this compares bytes and kinds as LLVM does
fn cell_covers(cell: u64, access: u64): bool {
```

These are the project with the version that our code was last compared with, the file, the names in it, and what became of them: `translated`, `adapted`, `table`, `test` or `idea`. [comments.tower](../scaffolding/upstream/comments.tower) explains each part. If a routine takes a loop from one project and a formula from another, it gets a line for each, also for small helpers.

The step `upstream/sources of this repository` reads all these lines in every check. It fails if a line is wrong, if its source has changed since the version that it names, or if a license is missing.

## Port something

1. The project has to be in [projects.tower](../scaffolding/upstream/projects.tower), with its license. Read that license before you add one. From a project without a license row nothing may be copied, only an `idea` taken.
2. Write the lines. `sh .githooks/check upstream/upstream` compiles the tool to `~/.cache/tower/check/CLONE/build/upstream/upstream`, and `upstream names FILE...` prints what a line can name in a file of theirs.
3. The first line of our file names all licenses in it, and the copyright statements of the other files stand below:

   ```tower
   // SPDX-License-Identifier: MIT AND BSD-3-Clause
   // Copyright (c) 2016, Cormac Flanagan (University of California, Santa Cruz)
   //                     and Stephen Freund (Williams College)
   ```

4. If everything else in the file is our own, say `// Origin: tower` above its imports. The folders in `port_folders` need this, because there every function has to say where it comes from. It never replaces the line above a ported routine.
5. Run `upstream lock .` in the repository. It gets the cited files from their official address and writes down how each routine looks, in [lock.tsv](../scaffolding/upstream/lock.tsv), and the texts of the licenses in `licenses/`. Commit both. If a license only stands in the sources themselves, as Sun's does, write its text there by hand.
6. `sh .githooks/check upstream/` says whether something is missing.

Only `lock` needs the network. It asks for the cited files and nothing else.

## When a project has a new version

Add it to `versions` in projects.tower, make it the `current` one, and run `upstream lock .`. Then the check names every line whose routine has changed. Compare each with our code. Either take the change over and write the new version into the line, or leave the old version and say why below it:

```tower
//   Behind: since LLVM 21 the program may not use the rest of the frame behind its variables. Here it may
```

Lines whose routine is the same can keep their version.

## What a download says about it

`THIRD-PARTY-NOTICES.txt` in a native download names every project that we have code of, with its license. Nobody writes it by hand. `upstream notices` makes it from the lock and `licenses/`, so a new source is in the next download by itself, and a step fails if a module in the download has a source that the notices don't name.

It also names the libraries of others that lie beside the compiler, such as LLVM's. They are in the table `shipped` in projects.tower. The step fails for a library that isn't there, and when check/downloads.tower gets another version of one. Then read the license of that version, compare the text in `licenses/` with it, and change the row.

## What the check does not see

- A ported routine without a line, outside of `port_folders`. Whether `Origin: tower` is true, and whether a line names all sources.
- A change in something that the routine only calls or uses, such as a helper, a macro or a table. Name those too if you ported them.
- A change in the comments of the source. It compares only code, so look at the comments when you compare.
