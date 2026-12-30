"""Run the frozen spring pair on Windows. WSL is used only to build COFF."""

import argparse
import csv
import hashlib
import io
from pathlib import Path
import re
import os
import shutil
import statistics
import struct
import subprocess as sp
import tempfile

REVISION = "4aeb71ae7a1c6e1dc505258110fdba4a09e0aabd"
SIZES = (17, 1025, 16385)
TICKS = 128
SAMPLES = 11
BENCH = Path("scaffolding/benchmarks/intgine")
DLL_SHA = "cb4a40e05cb2220bc8a7f8cceecbb8a6b0faa179b903054713585eb69b89c02e"
REFUSALS = ("extent-minus-one", "misaligned", "null", "zero-count", "oversized-count",
            "target-minus-one", "target-at-count", "x-below", "x-above", "y-below", "y-above")
EDITOR = "6000.6.8f1 (237b6593792b)"


def run(*args, **kwargs):
    return sp.run(args, check=True, **kwargs)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("editor", type=Path, help="Pinned Windows Unity.exe")
    parser.add_argument("output", type=Path, nargs="?", help="New short directory for the worktree, Unity project and evidence")
    parser.add_argument("--bounded", action="store_true", help="Pair the bounded raw Burst job with the frozen DLL")
    parser.add_argument("--verify", action="store_true", help="Recheck retained bounded-run logs and artifacts")
    args = parser.parse_args()
    if args.verify:
        if args.output is None or not args.bounded:
            parser.error("--verify requires OUTPUT and --bounded")
        verify(args.editor, args.output.resolve())
        return
    if args.output is None:
        out = Path(tempfile.mkdtemp(prefix="tower-spring-"))
    else:
        out = args.output.resolve()
        out.mkdir()
    print(f"Artifacts: {out}", flush=True)
    frozen = out / "frozen"
    project = out / "unity"
    evidence = out / "evidence"
    evidence.mkdir()
    run("git", "-c", "core.longpaths=true", "-c", "core.autocrlf=false",
        "worktree", "add", "--detach", str(frozen), REVISION)
    build = (
        "cd bootstrap/linux-x64 && sha256sum -c SHA256SUMS && cd ../.. && "
        "clang-19 --version && lld-link-19 --version && "
        "bootstrap/linux-x64/towerc scaffolding/benchmarks/intgine/standalone/scene_abi.tower "
        "--library --emit object --target x86_64-pc-windows-msvc --cc clang-19 --raw-ir ../tower.raw.ll --optimized-ir ../tower.opt.ll -o ../scene.obj && "
        "lld-link-19 /dll /noentry /nodefaultlib /noimplib /machine:x64 /Brepro "
        "/export:intgine_fixture_v1_words /export:intgine_fixture_v1_init "
        "/export:intgine_fixture_v1_tick /out:../intgine_fixture.dll ../scene.obj && "
        "llvm-readobj-19 --coff-imports --coff-exports ../intgine_fixture.dll && "
        "llvm-objdump-19 -d ../intgine_fixture.dll > ../tower-x64.asm"
    )
    with (out / "build.log").open("wb") as log:
        run("wsl", "--cd", str(frozen), "--", "bash", "-c", build, stdout=log, stderr=sp.STDOUT)
    source = frozen / BENCH
    lock = source / "entity_iteration/unity/Packages/packages-lock.json"
    shutil.copytree(lock.parent.parent, project)
    fixture = Path(__file__).with_name("SpringPair.cs")
    shutil.copy2(fixture, project / "Assets")
    (project / "Assets/csc.rsp").write_text("-unsafe\n", encoding="ascii")
    plugins = project / "Assets/Plugins"
    plugins.mkdir()
    dll = out / "intgine_fixture.dll"
    if args.bounded and digest(dll) != DLL_SHA:
        raise ValueError("Tower DLL differs from the published spring baseline")
    shutil.copy2(dll, plugins)
    run("dotnet", "build", str(source / "standalone/Standalone.csproj"), "-c",
        "Release", "-o", str(out / "oracle"), "--nologo")
    shutil.copy2(dll, out / "oracle")
    host = ("dotnet", str(out / "oracle/Standalone.dll"))
    hashes = []
    for count in SIZES:
        seeded = run(*host, "generate", str(count), str(TICKS), "0", capture_output=True).stdout
        if len(seeded) != 3 + TICKS * 4:
            raise ValueError("Unexpected standalone command length")
        tail = seeded[:3] + struct.pack("<HbbHbb", count - 2, 127, -128, count - 1, -128, 127) + seeded[11:]
        for mode, commands in (("seeded", seeded), ("tail", tail)):
            (out / f"{count}-{mode}.in").write_bytes(commands)
            raw = run(*host, "native-check", input=commands, capture_output=True, cwd=out).stdout
            if len(raw) != 8 * TICKS:
                raise ValueError("Unexpected standalone checksum count")
            hashes.extend(f"{value:016x}" for value, in struct.iter_unpack("<Q", raw))

    oracle = out / "oracle.txt"
    oracle.write_text("\n".join(hashes) + "\n", encoding="ascii")
    artifacts = [source / "standalone" / name for name in ("scene.tower", "scene_abi.tower", "fixed_math.tower", "Measure.cs", "Scene.cs")]
    artifacts += [lock, fixture, dll, out / "scene.obj", out / "tower-x64.asm", out / "tower.raw.ll", out / "tower.opt.ll", oracle,
                  *sorted(out.glob("*.in")), out / "oracle/Standalone.dll", frozen / "bootstrap/linux-x64/towerc", args.editor]
    (evidence / "sha256.txt").write_text("".join(f"{digest(path)}  {path.name}\n" for path in artifacts))
    with (evidence / "host.txt").open("wb") as log:
        run("powershell", "-NoProfile", "-Command",
            "Get-CimInstance Win32_OperatingSystem | Select-Object Caption,Version,TotalVisibleMemorySize | Format-List; "
            "Get-CimInstance Win32_Processor | Select-Object Name,NumberOfCores,NumberOfLogicalProcessors | Format-List; "
            "powercfg /getactivescheme; dotnet --version", stdout=log)

    for trial in (1, 2):
        run_trial(args.editor, out, trial, hashes, args.bounded)

    for trial in (1, 2):
        print((evidence / f"summary-{trial}.txt").read_text(), end="")
    if args.bounded:
        export_burst(args.editor, out, lock)


def export_burst(editor, out, lock):
    project = out / "unity"
    editor_scripts = project / "Assets/Editor"
    editor_scripts.mkdir(exist_ok=True)
    shutil.copy2(BENCH / "code_export/BurstCodeExport.cs", editor_scripts)
    for mode, job in (("spring", "SpringTick"), ("spring-bounded", "BoundedSpringTick")):
        target = out / f"burst-{mode}"
        log = out / f"export-{mode}.log"
        if not target.exists():
            target.mkdir()
            env = os.environ | {"TOWER_BURST_FIXTURE": mode, "TOWER_BURST_EXPORT": str(target)}
            run(str(editor), "-batchmode", "-nographics", "-quit", "-projectPath", str(project),
                "-executeMethod", "BurstCodeExport.Run", "-job-worker-count", "1", "-logFile", str(log), env=env)
        if EDITOR not in log.read_text(encoding="utf-8", errors="replace"):
            raise ValueError(f"Unexpected export Editor in {log}")
        validate_export(target, job)
        (out / "evidence" / f"burst-{mode}.sha256").write_text(
            "".join(f"{digest(path)}  {path.name}\n" for path in sorted(target.iterdir())),
            encoding="ascii")
    if digest(project / "Packages/packages-lock.json") != digest(lock):
        raise ValueError("Unity changed the pinned package lock during export")



def validate_export(target, job):
    identity = (target / "identity.txt").read_text(encoding="utf-8")
    if f"Job={job}\n" not in identity:
        raise ValueError(f"Wrong Burst job in {target}")
    control = (target / "control.txt").read_text(encoding="utf-8").strip()
    if control and not re.search(r"unable to compile|failed to compile", control, re.I):
        raise ValueError(f"Invalid target accepted in {target}")
    for cpu, triple in (
        ("X86_SSE2", "i386-pc-windows-msvc-coff"),
        ("X64_SSE2", "x86_64-pc-windows-msvc-coff"),
        ("ARMV7A_NEON32", "armv7-pc-linux-elf"),
        ("ARMV8A_AARCH64", "aarch64-pc-windows-msvc-coff"),
    ):
        raw, opt, asm, passes = [
            (target / f"{cpu}.{stage}.txt").read_text(encoding="utf-8")
            for stage in ("raw", "opt", "asm", "passes")
        ]
        if any(f'target triple = "{triple}"' not in ir or job not in ir
               or not re.search(r"shl (?:[a-z]+ )*i64 [^\n]+, 26", ir) for ir in (raw, opt)):
            raise ValueError(f"Missing spring kernel or wrong target in {target}: {cpu}")
        if raw.count(" = alloca ") <= opt.count(" = alloca ") or not re.search(
            r"(?m)^\s+(?:mov|ldr|str|add)\s", asm
        ) or "Remark Type:" not in passes:
            raise ValueError(f"Missing assembly, IR stage or pass diagnostics in {target}: {cpu}")


def verify(editor, out):
    evidence = out / "evidence"
    manifest = {name: sha for sha, name in (
        line.split("  ", 1) for line in (evidence / "sha256.txt").read_text().splitlines()
    )}
    fixture = Path(__file__).with_name("SpringPair.cs")
    lock = out / "frozen" / BENCH / "entity_iteration/unity/Packages/packages-lock.json"
    exporter = BENCH / "code_export/BurstCodeExport.cs"
    for path in (fixture, editor, lock, out / "oracle.txt", *out.glob("*.in"),
                 out / "tower.raw.ll", out / "tower.opt.ll", out / "tower-x64.asm"):
        if digest(path) != manifest[path.name]:
            raise ValueError(f"Artifact differs from the timed input or output: {path}")
    if digest(out / "intgine_fixture.dll") != DLL_SHA or digest(
        out / "unity/Assets/Plugins/intgine_fixture.dll"
    ) != DLL_SHA:
        raise ValueError("Tower DLL differs from the published spring baseline")
    if digest(exporter) != digest(out / "unity/Assets/Editor" / exporter.name):
        raise ValueError("Burst exporter differs from the one used in the retained run")
    hashes = (out / "oracle.txt").read_text().splitlines()
    with tempfile.TemporaryDirectory(prefix="spring-recheck-") as directory:
        for trial in (1, 2):
            parse(out / f"unity-{trial}.log", Path(directory), trial, hashes, True)
            for prefix, suffix in (("checks", "csv"), ("samples", "csv"),
                                   ("refusals", "csv"), ("summary", "txt")):
                name = f"{prefix}-{trial}.{suffix}"
                if digest(Path(directory) / name) != digest(evidence / name):
                    raise ValueError(f"Retained evidence differs from Editor log: {name}")
    for mode, job in (("spring", "SpringTick"), ("spring-bounded", "BoundedSpringTick")):
        target = out / f"burst-{mode}"
        validate_export(target, job)
        for line in (evidence / f"burst-{mode}.sha256").read_text().splitlines():
            sha, name = line.split("  ", 1)
            if digest(target / name) != sha:
                raise ValueError(f"Burst export artifact differs: {target / name}")
    print("Verified both native sessions, frozen Tower DLL, and both Burst export matrices")


def run_trial(editor, out, trial, hashes, bounded):
    evidence = out / "evidence"
    project = out / "unity"
    lock = out / "frozen" / BENCH / "entity_iteration/unity/Packages/packages-lock.json"
    env = os.environ | {"SPRING_ORACLE": str(out / "oracle.txt"),
                        "SPRING_MODE": "bounded" if bounded else "checked"}
    log = out / f"unity-{trial}.log"
    script = (
        "$ErrorActionPreference = 'Stop'; "
        "$editors = Get-Process Unity -ErrorAction SilentlyContinue; "
        "if ($editors) { $editors | Wait-Process -Timeout 30 }; "
        "if (Get-Process Unity,tower,towerc -ErrorAction SilentlyContinue) { throw 'Existing Unity or Tower compiler process' }; "
        r"(Get-Counter '\Processor(_Total)\% Processor Time' -SampleInterval 1 -MaxSamples 5).CounterSamples.CookedValue; "
        "if (Get-Process Unity,tower,towerc -ErrorAction SilentlyContinue) { throw 'Benchmark executor became busy' }"
    )
    with (evidence / f"idle-{trial}.txt").open("wb") as idle:
        run("powershell", "-NoProfile", "-Command", script, stdout=idle)
    run(str(editor), "-batchmode", "-nographics", "-projectPath", str(project),
        "-executeMethod", "SpringPair.Run", "--burst-force-sync-compilation",
        "-job-worker-count", "1", "-logFile", str(log), env=env)
    if digest(project / "Packages/packages-lock.json") != digest(lock):
        raise ValueError("Unity changed the pinned package lock")
    parse(log, evidence, trial, hashes, bounded)

def parse(log, evidence, trial, hashes, bounded):
    text = log.read_text(encoding="utf-8", errors="replace")
    if EDITOR not in text or text.count("\nSPRING_PASS\n") != 1:
        raise ValueError(f"Wrong Editor version or missing pass in {log}")
    checks = re.findall(r"^SPRING_HASH,(\d+),(False|True),(\d+),([0-9a-f]{16})$", text, re.M)
    expected = [(str(count), str(tail), str(tick), hashes[(2 * i + tail) * TICKS + tick])
                for i, count in enumerate(SIZES) for tail in (False, True) for tick in range(TICKS)]
    if checks != expected or any(f"SPRING_MANAGED_CONTROL,{count},1" not in text for count in SIZES):
        raise ValueError(f"Missing qualification evidence in {log}")
    if bounded:
        refusals = re.findall(r"^SPRING_REFUSAL,(\d+),([a-z-]+)$", text, re.M)
        if refusals != [(str(count), name) for count in SIZES for name in REFUSALS]:
            raise ValueError(f"Missing refusal evidence in {log}")
        (evidence / f"refusals-{trial}.csv").write_text(
            "bodies,control\n" + "".join(f"{count},{name}\n" for count, name in refusals))
    burst_arm = "burst-bounded-job" if bounded else "burst"
    if text.index("\nSPRING_QUALIFIED\n") > text.index("\nSPRING_SAMPLE,"):
        raise ValueError("Timing preceded qualification")
    header = ("bodies", "sample", "order", "arm", "wall_ticks", "cpu_100ns", "thread_cpu_100ns",
              "caller_gc_bytes", "working_set_bytes", "peak_working_set_bytes", "unity_allocated_bytes")
    rows = list(csv.reader(io.StringIO("\n".join(re.findall(r"^SPRING_SAMPLE,(.+)$", text, re.M)))))
    expected_order = [(str(count), str(sample), str(order), "tower" if (order + sample) % 2 else burst_arm)
                      for count in SIZES for sample in range(SAMPLES) for order in range(2)]
    if [tuple(row[:4]) for row in rows] != expected_order:
        raise ValueError("Missing or misordered sample")
    with (evidence / f"samples-{trial}.csv").open("w", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(header)
        writer.writerows(rows)
    with (evidence / f"checks-{trial}.csv").open("w", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(("bodies", "tail", "tick", "checksum"))
        writer.writerows(checks)
    config = re.search(r"^SPRING_CONFIG .+$", text, re.M).group()
    hz = int(re.search(r"hz=(\d+)", config)[1])
    options = re.search(r"^SPRING_OPTIONS .+$", text, re.M).group()
    lines = [config, options, "bodies,arm,wall_p50_us,wall_p95_us,cpu_p50_us,cpu_p95_us,thread_cpu_p50_us,thread_cpu_p95_us,caller_gc_p50_bytes,caller_gc_p95_bytes"]
    for count in SIZES:
        for arm in (burst_arm, "tower"):
            group = [row for row in rows if row[0] == str(count) and row[3] == arm]
            wall = sorted(int(row[4]) * 1e6 / hz for row in group)
            cpu = sorted(int(row[5]) / 10 for row in group)
            thread_cpu = sorted(int(row[6]) / 10 for row in group)
            gc_bytes = sorted(int(row[7]) for row in group)
            # Nearest-rank p95 is the maximum of 11 observations.
            lines.append(f"{count},{arm},{statistics.median(wall):.1f},{wall[-1]:.1f},{statistics.median(cpu):.1f},{cpu[-1]:.1f},"
                         f"{statistics.median(thread_cpu):.1f},{thread_cpu[-1]:.1f},"
                         f"{statistics.median(gc_bytes)},{gc_bytes[-1]}")
    (evidence / f"summary-{trial}.txt").write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
