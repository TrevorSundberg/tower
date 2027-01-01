# Historical build inputs

The working tree contains the current bootstraps and the fixtures used by
the automated checks. Older packages and captures are still in source
commit [60a9ff6c5](https://github.com/TrevorSundberg/tower/tree/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a).
The [SHA-256 manifest](archived-inputs.sha256) identifies every file moved
out of the working tree. Historical lab notes refer to these original paths.

## Recover a single file

Run the following from the repository root with Bash. The example restores
the surface depth kit at its original path for the replay instructions. It
refuses to overwrite an existing file.

```bash
set -eo pipefail
source_commit=60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a
path=distributions/tower-surface-depth-61e37c6f-linux-x64.tar.gz
if ! git cat-file -e "$source_commit^{commit}" 2>/dev/null; then
    git fetch --no-tags --depth=1 origin "$source_commit"
fi
git archive "$source_commit" -- "$path" | tar -xkf -
awk -v p="$path" '$2 == p' docs/archived-inputs.sha256 | sha256sum -c -
```

Some replay scripts of the examples need such an archive. Recover it when one of
them says that it is missing.

Keep recovered files out of commits. Each raw file link in the example
guides also points to the pinned source revision. For a separate historical
checkout, extract the two folders into an empty directory and check every
entry against the manifest.

```bash
destination=$(mktemp -d)
git archive "$source_commit" distributions docs/evidence | tar -xf - -C "$destination"
(cd "$destination" && sha256sum -c -) < docs/archived-inputs.sha256
```

## Site inputs

The [linker test inputs](https://github.com/TrevorSundberg/tower/releases/tag/linker_tower_production_8c51600f)
preserve the normalized compiler archive from `f7545d65` and the browser
comparison site from `7248db2d`. Each consumer checks its download against
a fixed digest. The linker test also supports a local Git mirror as its
second argument. The general CLI release remains separate.

## What can follow

These archives are still in the working tree. The source commit above has the
same bytes, so they can move in the same way.

| File | MiB | Who reads it |
| --- | --- | --- |
| `docs/evidence/windows-display-modes.zip` | 1.28 | `windows_display_modes.yml` |
| `docs/evidence/windows-display-placement.zip` | 0.07 | `windows_display_modes.yml` |
| `docs/evidence/generated-draw-win64.zip` | 1.17 | `windows_transitions.yml`, `windows_window.yml` |
| `docs/evidence/vertex-window-win64.zip` | 1.18 | `windows_transitions.yml` |
| `docs/evidence/perspective-window-win64.zip` | 1.19 | `windows_transitions.yml` |
| `docs/evidence/three-quarter-window-win64.zip` | 1.18 | `windows_transitions.yml` |
| `docs/evidence/win64_window_probe.exe` | 0.06 | `windows_transitions.yml` |
| `scaffolding/benchmarks/intgine/code_export/evidence/tower-burst-code-export-text.tar.gz` | 3.09 | Its README |
| `scaffolding/benchmarks/intgine/spring_burst_windows/evidence/bounded/codegen.tar.gz` | 0.71 | Its README |

The three workflows have to fetch their files before these can go. Each of them
also starts when one of its files is deleted.
