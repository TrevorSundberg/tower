# Reproduce the mixed sRGB attachment comparison on host 12

The probe uses the exact guest and group from PR 46. It measures the four
fragment output words in a linear float attachment, then checks two ordinary
Tower fragments on the same GPUDevice through the resident and direct WebGPU
paths. Only the diagnostic float attachment and matching pipeline target
override the guest format. That draw maps its result and omits the incompatible
canvas copy. Every 8-bit draw copies to the opaque canvas and has an independent
PNG readback. The comparison retains each staging row's 4 pixels at byte pitch
256. The files on disk contain tightly packed rows in texture storage order.

Use Linux x64, the existing LLVM 19 / Wasm linker environment and the locked
Playground Node dependencies. Supply the two assignment archives as
`MIXED_ARCHIVE` and `COLOR_ARCHIVE`. Run with Bash from this probe's checkout.
The pinned source snapshots provide the imports used by each original tool.

```bash
set -euo pipefail
repo=$PWD
probe=$repo/scaffolding/tests/webgpu
job=$(mktemp -d)
mkdir -p "$job"/{mixed,color,site,out}
echo "31882111046423d081151073d65bf8369db58fc4471e73764792c40b6355fa01  $MIXED_ARCHIVE" | sha256sum -c -
echo "2ee65ff63507af0e3749338625cc77b45591a6632dd8dd929ca41841a9528bdb  $COLOR_ARCHIVE" | sha256sum -c -
tar xzf "$MIXED_ARCHIVE" -C "$job/mixed"
tar xzf "$COLOR_ARCHIVE" -C "$job/color"
(cd "$job/mixed" && bash check-observation.sh)
(cd "$job/color" && sha256sum --quiet -c SHA256SUMS)
git archive e1d522c5fc9b5adfcc8102cd92dccad4809e4d36 scaffolding bootstrap | tar xf - -C "$job/mixed"
git archive a9b48768c35f81cb4d9d80560c61e18d5836d407 scaffolding | tar xf - -C "$job/color"
cp "$job/mixed"/serve/{graphics-imports.mjs,host-bytes.mjs,index.html,mixed.wasm,triangle.wgsl,mixed_group_fragment.wgsl} "$job/site/"
cd "$job/mixed"
tc=bootstrap/linux-x64/towerc
common=(--jobs 1 --foundation scaffolding/foundation.tower --target wasm32-unknown-unknown)
"$tc" "$probe/unbound_attachment.tower" "${common[@]}" -o "$job/site/unbound.wasm"
"$tc" "$probe/attachment_reference.tower" "${common[@]}" -o "$job/out/cpu.wasm"
cd "$job/color"
for entry in constant boundary; do
  final-driver/towerc "$probe/srgb_probe_colors.tower" "${common[@]}" \
    --providers scaffolding/library/graphics/providers/catalog.tower --emit shader \
    --shader-asset "$entry" --shader-stage fragment --entry "$entry" --webidl -o "$job/site/$entry.wgsl"
done
```

On slot 12, source `/tmp/tower-f421/env` before compilation and
`/tmp/tower-432c04a4/browser-env` before launching the observer. Those are the
existing worker's compiler/loader, Chromium and NVIDIA Vulkan ICD settings.
Use a free loopback port and a private runtime directory.

```bash
unset DISPLAY WAYLAND_DISPLAY
export XDG_RUNTIME_DIR="$job/runtime"
mkdir -m 700 "$XDG_RUNTIME_DIR"
python3 -m http.server 18793 --bind 127.0.0.1 --directory "$job/site" >"$job/out/http.log" 2>&1 &
server=$!
trap 'kill "$server"; wait "$server" || true' EXIT
for i in {1..50}; do
  if curl -fsS http://127.0.0.1:18793/ >/dev/null; then break; fi
  sleep .1
done
flock -n /tmp/tower-host12-timing.lock node "$probe/observe_srgb_attachment.mjs" \
  http://127.0.0.1:18793/ "$job/out/final" "$job/mixed" "$job/site" "$job/out/cpu.wasm"
```

On the assigned device, the comparison exits 0 when it verifies the two CPU
controls, the archived sample results and the resident/direct agreement. The
original ideal-byte acceptance is separately visible with
`jq -e '.originalDifferences == []' "$job/out/final/comparison.json"`, which
exits 1. The original end-to-end observer's two exit files in the mixed input
also contain 1. `comparison.json` records the measured words, ideal and observed
logical bytes, and exact mismatch offsets. Each draw's JSON, binary mapping
and applicable PNG preserve its own evidence.

| Input or payload | SHA-256 from this run |
| --- | --- |
| Mixed guest | `c54192d8b7dc770496b068602db26387ff24ab59d78823c1c2e8d0b15d755b54` |
| Mixed oracle Wasm | `3167eb6454a9f42720948e038b441d9f5c38339e4608cee7b72d42763ed53bc1` |
| PR 46 WebGPU bridge | `3c228448572a8d006a9511544a13c05b55c0f7a85816320f10792ca14bef6418` |
| Vertex WGSL | `a50fe12d14bbf49920b269ce52d524353aeb3533715191654ed5e1670cedb902` |
| Original mixed fragment WGSL | `420b346e06ba9683fac30bb8ab761d92d6a0a5f786a0e359e6be98ad86586b6b` |
| Checked color driver | `a3fc9e3ffb72a9beb246091822ca0fb419015f0136c6a40c748e08123a00d1ee` |
| Tower constant and boundary source | `d08bc755f734b199325d15ba9088039c11a1167a21aaaefe1b59e31cadd3d372` |
| Constant WGSL | `c13f39ce96d004a5d57caaabfc3d82d506a6152d78fb3374ca2755fbd578122a` |
| Boundary WGSL | `4bada8b1125ff5c82bdf29ae5ded5af49fa65b3ac82eff535f3f147e41b4099a` |
| Binding-free guest Wasm | `1f131f0605dcaea301174d106f30308740434ea07fe31cd90b5ba130a54b792c` |
| Word reference Wasm | `5f4fe1594376aea98841bac5e3d7d98c0fd0fbe6e80b2b175e084d0988c2b9d3` |

The repeated measurements and transfer controls are in the
[project journal](../../../docs/temporal-opcode-research-journal.md#the-mixed-srgb-blue-byte-on-the-rtx-4070-ti).
