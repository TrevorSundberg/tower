# The native download

A design of 1 January 2027. Each section says at its end what of it exists.

Today's portable GitHub release is 52 to 63 MB per system and runs the WebAssembly compiler with Node 22.
The native archives built by `sh .githooks/check release` contain the system's own compiler and LLVM's library.
They run without Node.
The [release steps](#releases) below explain what still has to change before the installer uses them.

## The archives

| File | System |
| --- | --- |
| `tower-linux-x64.tar.gz`, `tower-linux-arm64.tar.gz` | Linux with glibc 2.28 or newer |
| `tower-macos-x64.tar.gz`, `tower-macos-arm64.tar.gz` | macOS 11 or newer |
| `tower-windows-x64.zip` | Windows 10 or newer. Windows on Arm runs it, too |

The names of the files stay as they are, because the installers of every version look for them. Each has one folder
`tower/`:

| In it | What |
| --- | --- |
| `tower`, `tower.exe` | The native compiler |
| `tower.cmd` | Only on Windows, one line that starts `tower.exe`, for whoever still has the old installer |
| `LLVM-C.dll`, elsewhere `lib/` | LLVM's library, and on Linux and macOS the libraries that it needs |
| `lib/version.txt` | The publisher adds one line, `Tower TAG (REVISION)`. `--version` prints it and the installers compare it |
| `lib/built-from.txt` | The SHA-256 of the compiler in it, and the address and SHA-256 of LLVM |
| `share/tower/` | The language, the library, and `targets/` with the objects of the runtimes. Also [`language.image`](modules.md#the-image-of-the-language), which only fits the compiler in the same archive |
| `share/tower/host/` | The [headless tool catalogs](platform-modules.md#tools-without-a-window) and their provider modules |
| `share/tower/test/` | `native-test.o` and `memory.a` for [native tests with an installed provider](platform-modules.md#run-a-test-against-the-installed-file-provider) |
| `LICENSE` | Tower's license |
| `THIRD-PARTY-NOTICES.txt` | [Sources and licenses](ported-code.md#what-a-download-says-about-it) for code used in Tower and the libraries shipped for this system |

For [dynamic imports](modules.md#dynamic-imports), the native compiler on Linux x64, Linux Arm64, Windows x64
and Apple silicon also has its own reload runtime in `share/tower/`. From the repository's `distribution/` folder, create a `live/`
directory and run `tower example/dynamic.tower -o live/program`. Edit the copy of `answer.tower` beside the
program and run it. The program uses a copy of the installed compiler's LLVM libraries. Intel Macs do not support reload.
The small bootstrap archives leave out the runtime and the image of the language on every system.

An installer also installs older versions, so it takes both forms.

One computer builds all five. The compiler of the tree compiles itself for each system, and Tower's own linkers link
it. The archives have sorted entries, and no times, owners or commits. So the same inputs give the same bytes on
every computer, and a Mac can prove that by building the archive once more. Windows has LLVM 19.1.7 for that and the
others 19.1.1. With both, the compiler's own modules for Linux on Arm are the same byte for byte, and so are 22 test
programs for eleven targets.

A commit check builds the compiler for its own computer and for Linux on arm64, and runs both. The others, and all
archives, are steps whose names begin with `release/`. They run only when somebody asks, with
`sh .githooks/check release`, or when `--copy` wants a file that they make. The compiler for Linux x64 runs in the
emulator, too. For one of a Mac, every function that it calls has to exist in macOS or in LLVM's library, because only
a Mac can run it.

Exists: the steps, in `scaffolding/check/area_release.tower`. [Compilers for other
systems](ci/check.md#compilers-for-other-systems) says what they make and try.

## Releases

Today Jenkins archives the site. The [portable publisher](../distribution/README.md) uses it to build the downloads.
For native publication Jenkins will also need to keep the five archives and their `SHA256SUMS`.
Run `sh .githooks/check release/` to check the installed tools and each archive's notices.
Then `sh .githooks/check --copy release/downloads=FOLDER` copies the six files. Copying alone selects only the steps
needed to make the files. Results count until an input changes.

LLVM's library is most of an archive. Compressing it takes 7 to 10 minutes on one processor, for each of the five
systems, and a build of 20 minutes has no room for that. So it is a step of its own, `release/for/SYSTEM/llvm.gz`, and
its result counts in all clones on the computer until LLVM, the packing program or the compiler of that program
changes. Before a commit that changes one of them lands, and before the first build of all, run this on the computer
that builds, with the same `~/.cache/tower`:

```sh
sh .githooks/check release/downloads/
```

The [native publisher](../distribution/publisher.tower) prepares a release for each successful build on the computer
that has the login for it. It compares the archives with their digests and adds `tower/lib/version.txt` when the
release number is known. All bytes from Jenkins stay as they are.

- A gzip file may consist of several parts. So `version.txt` becomes a part of its own in front of the archive. It has
  to be the first, because every `tar` stops at the mark for the end in the other one.
- In the zip it comes behind the other files, and the list of all files at the end is written anew.

GNU tar and the tar of Windows, which macOS has as well, unpack both without a word. Then the program uploads a draft
with ten files, compares the digests that GitHub shows, and publishes it. It can be interrupted at any point and goes
on with the next start. It needs `git`, `gh` and `kinmen-team`, but no compiler, no Node and no `jq`.

Exists: the program and its [tests](../distribution/publisher_test.tower), which run on every computer and play GitHub
and Jenkins themselves. They interrupt a publication at each of its commands. Not yet: the archives in Jenkins. Until
then [package.tower](../distribution/package.tower) publishes as before.

Changing from one to the other takes the owner of that computer a few minutes:

1. Let the old publisher finish the last build before the change and pause it. It refuses a build that has other files
   than `site.tar.gz` and `site.sha256`.
2. Let Jenkins keep the six files, too. It can do that as soon as `internal.sh` starts the new check.
3. `sh .githooks/check publish/` compiles and tests the new program. Copy it from
   `~/.cache/tower/check/CLONE/build/publish/publisher` to its place. Try it in an empty folder with
   `publisher --rehearse CLONE NUMBER`, which puts the files of a build together and publishes nothing.
4. Start `publisher --poll CLONE` once a minute where the old one ran, in the same folder with its `cursor`.

## Tests on GitHub's computers

Jenkins has Linux x64. GitHub gives public projects computers of the other systems for free:

| Name | Processors | Memory |
| --- | --- | --- |
| `ubuntu-24.04-arm` | 4 | 16 GB |
| `macos-15` (Arm) | 3 | 7 GB |
| `macos-15-intel` | 4 | 14 GB |
| `windows-11-arm`, with the compiler for x64 | 4 | 16 GB |

Each has 14 GB of room and six hours for one job. There may be 20 jobs at once, 5 of them on Macs.

[One workflow](../.github/workflows/other_systems.yml) has two jobs for each system:

- `download` unpacks the archive that people download and uses it as its owner would. Then the installer of that system
  installs it.
- `check` starts the complete check, or the steps that somebody names. So everything that it finds can be repeated
  elsewhere.

`check` keeps `~/.cache/tower` from one run on a system to the next. A result counts until something that its step reads
changes, so the next run only repeats the rest. One that stops at its limit of 320 minutes goes on where it was when
somebody starts it again. GitHub keeps 10 GB of this for the whole project and throws away what nobody has used for a
week. After that a run begins from nothing.

Somebody starts it by hand. `release` names the release whose compilers it takes, and `system` one of the four:

```sh
gh workflow run other_systems.yml -f release=first-70a4c9447                        # both jobs, on all four
gh workflow run other_systems.yml -f release=first-70a4c9447 -f system=linux-arm64 -f steps='library/;execution/'
gh workflow run other_systems.yml -f release=v0.3.0                                 # only its download, which has to be native
```

`fault` shows that the check finds a mistake on that system. It is a command of `sed` and a file, which that run changes
first. The run passes when the check fails:

```sh
gh workflow run other_systems.yml -f release=first-70a4c9447 -f system=macos-arm64 -f steps=library/ -f fault='s/FROM/TO/ scaffolding/library/FILE.tower'
```

It may only read the repository. It has no secrets, and other people's actions are pinned to a commit. What the steps
printed can be downloaded from the page of the run for a week.

Later it is to start itself every few hours with the newest `main`. It can't run for each commit: when the next one
comes, GitHub cancels the run that still waits, and a cancelled run counts as failed. A result is a mark at the commit
then, one for each system, and the last line of `sh .githooks/check --land` names the page with these marks. A red one
means that `main` is broken there, and that gets repaired before anything else.

Without `release`, the compilers come from [first.txt](../bootstrap/first.txt), as on every computer, and only `check`
runs. Archives that are only for that are published as pre-releases, `first-REVISION`. A normal one would become the
newest release, and the installers would take it.

Exists: the workflow. It has run on all four. On Linux for Arm the download passes everything, and the check everything
except programs that are recorded for Temporal, which the compiler makes only for x64 and WebAssembly so far. On both
Macs and on Windows for Arm, one fault each stopped most of the steps. The [journal](journal/2027-01-01.md) has them.
