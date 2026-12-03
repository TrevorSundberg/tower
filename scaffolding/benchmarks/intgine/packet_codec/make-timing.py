from pathlib import Path
import sys

fixture, out = map(Path, sys.argv[1:])
cs = (fixture / "PacketCodecCheck.cs").read_text()
cs = cs.replace("using System.IO;", "using System.IO;\nusing System.Diagnostics;")
cs = cs.replace("public NativeArray<uint> Result;", "public NativeArray<uint> Result;\n        public int Iterations;")
start = cs.index("            var sentinel = Packet.For(1);")
end = cs.index("            Wire[0]", start)
cs = cs[:start] + """            for (int repeat = 0; repeat < Iterations; repeat++)
                if (!RunBatch(length)) return;
            Result[1] = 1;
        }

        private bool RunBatch(int length)
        {
            var decoded = default(Packet);
""" + cs[end:]
start = cs.index("        private bool RunBatch")
end = cs.index("    public static void Run()", start)
cs = cs[:start] + cs[start:end].replace("return;", "return false;").replace("Result[1] = 1;", "return true;") + cs[end:]
cs = cs[:cs.index("        int[] counts")] + """        const int count = 65537;
        const int iterations = 64;
        using var wire = new NativeArray<byte>(count * WireSize + 2, Allocator.Persistent);
        using var result = new NativeArray<uint>(2, Allocator.Persistent);
        using var process = Process.GetCurrentProcess();
        var job = new CheckBatch { Wire = wire, Result = result, Iterations = iterations };
        BurstCompiler.Options.EnableBurstSafetyChecks = true;
        BurstCompiler.Options.ForceEnableBurstSafetyChecks = true;
        var lines = new string[21];
        for (int i = -5; i < lines.Length; i++)
        {
            var writable = result;
            writable[1] = 0;
            var cpu = process.TotalProcessorTime;
            long start = Stopwatch.GetTimestamp();
            job.Run();
            long elapsed = Stopwatch.GetTimestamp() - start;
            var cpuElapsed = process.TotalProcessorTime - cpu;
            if (result[1] != 1 || result[0] != 1206256466u)
                throw new InvalidOperationException("Burst packet timing check failed.");
            if (i >= 0)
                lines[i] = FormattableString.Invariant($"{elapsed * (1e9 / Stopwatch.Frequency):F0},{cpuElapsed.TotalMilliseconds * 1e6:F0},{result[0]}");
        }
        File.WriteAllLines(output, lines);
    }
}
"""
(out / "PacketCodecCheck.cs").write_text(cs)
tower = (fixture / "check.tower").read_text()
tower = tower[:tower.index("fn check_bounds()")] + tower[tower.index("fn check_batch("):]
start = tower.index("fn check_batch")
end = tower.index("    storage[0]", start)
tower = tower[:start] + """fn check_batch(count: u32, storage: u8*, checksum: u32*): bool {
    var length = convert(usize, count) * PacketBytes;
""" + tower[end:]
tower = tower[:tower.index("if !check_bounds()")] + """struct CodecTime { seconds: i64; nanoseconds: i64; }
extern fn clock_gettime(clock: i32, value: CodecTime*): i32;

fn nanos(clock: i32): i64 {
    var now: CodecTime;
    if clock_gettime(clock, &now) != 0 { trap("clock_gettime failed", 1); }
    return now.seconds * 1000000000 + now.nanoseconds;
}

var count: u32 = 65537;
var wire = alloc(u8, convert(usize, count) * PacketBytes + 2);
if wire == null { trap("wire allocation failed", 1); }
for (var i: i32 = -5; i < 21; i++) {
    var cpu = nanos(2);
    var start = nanos(1);
    var hash: u32 = 0;
    for (var repeat: u32 = 0; repeat < 64; repeat++) {
        if !check_batch(count, wire, &hash) { trap("packet timing check failed", 1); }
    }
    var elapsed = nanos(1) - start;
    var cpu_elapsed = nanos(2) - cpu;
    if hash != 1206256466 { trap("packet timing checksum mismatch", 1); }
    if i >= 0 {
        print(elapsed);
        print(cpu_elapsed);
        print(hash);
    }
}
free(wire);
"""
tower = tower.replace("    print(hash);\n    return", "    *checksum = hash;\n    return", 1)
(out / "check.tower").write_text(tower)
(out / "packet_codec.tower").write_bytes((fixture / "packet_codec.tower").read_bytes())