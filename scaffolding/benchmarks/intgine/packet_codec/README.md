# Seven-byte packet codec

Each record holds an 8-bit tag, a little-endian 16-bit sequence and a
little-endian 32-bit payload. The first record is `fe 34 12 ef cd ab 89`.
At row *i* the fields advance by 1, 1 and 2654435761 respectively, wrapping
at their wire widths. Each implementation encodes an entire batch beginning
at offset one, hashes its bytes in order with 32-bit FNV-1a, decodes every
row, and checks both guard bytes. Lengths zero through six must refuse a
single record and preserve the previous destination. At 65,537 rows the
sequence column wraps. Batch sizes 0, 1, 17, 1,025 and 65,537 produce the
five lines in [expected.txt](expected.txt).

## Tower

On Linux x64 with the documented LLVM/Clang 19 and native SDK, run from the
Tower repository root. The default executable path enables optimization.

```sh
set -eu
case_dir=scaffolding/benchmarks/intgine/packet_codec
out=$(mktemp -d)
compiler=bootstrap/linux-x64/towerc
"$compiler" "$case_dir/check.tower" --target x86_64-pc-linux-gnu --cc clang-19 \
    --emit exe --raw-ir "$out/raw.ll" --optimized-ir "$out/optimized.ll" -o "$out/check"
"$out/check" > "$out/tower.txt"
diff -u "$case_dir/expected.txt" "$out/tower.txt"
for target in x86_64-pc-linux-gnu aarch64-unknown-linux-gnu; do
    "$compiler" "$case_dir/check.tower" --target "$target" --emit object \
        --raw-ir "$out/$target.raw.ll" --optimized-ir "$out/$target.opt.ll" -o "$out/$target.o"
    llvm-objdump-19 -dr --no-show-raw-insn "$out/$target.o" > "$out/$target.asm"
    opt-19 -passes='default<O2>' -pass-remarks='(loop-vectorize|slp-vectorizer)' \
        -pass-remarks-analysis='(loop-vectorize|slp-vectorizer)' \
        -pass-remarks-missed='(loop-vectorize|slp-vectorizer)' -disable-output \
        "$out/$target.raw.ll" 2> "$out/$target.remarks.txt"
done
```

The remarks come from a separate LLVM pass over the captured input.
For the unoptimized execution repeat the executable check with
`--no-optimize` and a fresh output name.

## Unity Editor

Use an authorized editor and a fresh project directory. These shell commands
stage only the frozen public package manifest, lock and editor version.
Set `UNITY_EDITOR` to the matching executable. Run the CLI on the copy.

```sh
set -eu
case_dir=scaffolding/benchmarks/intgine/packet_codec
out=$(mktemp -d)
fixture="$out/project"
base=https://raw.githubusercontent.com/Unity-Technologies/EntityComponentSystemSamples
base="$base/5f77d4d2ac20d9367506e2ec49bd5618cd21756c/EntitiesSamples"
mkdir -p "$fixture/Assets/Editor" "$fixture/Packages" "$fixture/ProjectSettings"
for file in Packages/manifest.json Packages/packages-lock.json ProjectSettings/ProjectVersion.txt; do
    curl -fsSL "$base/$file" -o "$fixture/$file"
done
verify_lock() {
    (cd "$fixture/Packages" && sha256sum -c - <<'SUMS'
7baf954748cb636de460d43390d9b9dc2f4ccb19e8f644f27ec2b1e0529cc6b8  manifest.json
39f69e50e63b1665dc68b62edf2672896daaae6110060ed8968bd0c754d268cd  packages-lock.json
SUMS
    )
}
verify_lock
cp "$case_dir/PacketCodecCheck.cs" "$fixture/Assets/Editor/"
INTGINE_CODEC_OUTPUT="$out/unity.txt" "$UNITY_EDITOR" -batchmode -nographics -quit \
    -projectPath "$fixture" -executeMethod PacketCodecCheck.Run -logFile "$out/editor.log"
verify_lock
diff --strip-trailing-cr -u "$case_dir/expected.txt" "$out/unity.txt"
```

The C# entry schedules a synchronous-compile Burst job and checks a
`BurstDiscard` sentinel on return. A managed fallback, shortened allocation,
failed decode or missing output fails the check. Execution on the real Editor
and same-host comparison require their own receipts. This fixture exercises a
serial job. The ECS iteration workload needs its own Entities queries and evidence.
