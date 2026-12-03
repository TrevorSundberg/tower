using System.Diagnostics;

namespace IntgineComparison.Standalone;

internal readonly record struct Command(int Target, sbyte X, sbyte Y)
{
    public static Command Next(ref uint seed, int count)
    {
        seed = unchecked(seed * 1664525 + 1013904223);
        return new((int)(seed % (uint)count), unchecked((sbyte)(seed >> 24)), unchecked((sbyte)(seed >> 16)));
    }
    public const uint Seed = 0x31415926;
}

internal static class Measure
{
    public static void Run(int count, int ticks, int samples)
    {
        if (count is < 1 or > ushort.MaxValue || ticks < 1 || samples < 1)
            throw new ArgumentOutOfRangeException(nameof(count));
        var commands = new Command[ticks];
        uint seed = Command.Seed;
        for (int i = 0; i < ticks; i++) commands[i] = Command.Next(ref seed, count);
        using var process = Process.GetCurrentProcess();
        Console.WriteLine("mode,sample,bodies,ticks,wall_ns,cpu_100ns,managed_thread_alloc_bytes,working_set_bytes,process_peak_bytes");
        for (int sample = -2; sample < samples; sample++)
        {
            var managed = new Scene(count);
            var native = new NativeScene(count);
            // Alternate which implementation gets the first interval on each sample.
            for (int arm = 0; arm < 2; arm++)
            {
                bool useNative = ((arm + sample) & 1) != 0;
                long cpuStart = process.TotalProcessorTime.Ticks;
                long allocated = GC.GetAllocatedBytesForCurrentThread();
                long start = Stopwatch.GetTimestamp();
                if (useNative)
                    foreach (var command in commands) native.Advance(command.Target, command.X, command.Y);
                else
                    foreach (var command in commands) managed.Advance(command.Target, command.X, command.Y);
                long elapsed = Stopwatch.GetTimestamp() - start;
                allocated = GC.GetAllocatedBytesForCurrentThread() - allocated;
                long cpu = process.TotalProcessorTime.Ticks - cpuStart;
                if (sample >= 0)
                {
                    process.Refresh();
                    var ns = (long)((Int128)elapsed * 1000000000 / Stopwatch.Frequency);
                    Console.WriteLine($"{(useNative ? "tower" : "dotnet")},{sample},{count},{ticks},{ns},{cpu},{allocated},{process.WorkingSet64},{process.PeakWorkingSet64}");
                }
            }
            managed.Verify(native.State);
        }
    }
}
