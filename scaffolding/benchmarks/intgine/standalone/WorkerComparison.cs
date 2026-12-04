using System.Buffers.Binary;
using System.Diagnostics;

namespace IntgineComparison.Standalone;

internal readonly record struct IslandRange(int Offset, int Count)
{
    public int End => Offset + Count;
}

// Both arms use the same synchronous host scheduler. Each callback borrows one
// disjoint range from the live scene until Parallel.For joins the whole tick.
internal sealed class IslandWorkers
{
    readonly IslandRange[] ranges;
    readonly Action<IslandRange, int, sbyte, sbyte> advance;
    readonly Action<int> run;
    readonly ParallelOptions options;
    readonly (long Start, long Stop)[] intervals;
    readonly int count;
    Command command;

    public int Width => ranges.Length;
    public ReadOnlySpan<IslandRange> Ranges => ranges;
    public int PeakOverlap { get; private set; }
    public int OverlapTicks { get; private set; }

    public IslandWorkers(int count, int width, Action<IslandRange, int, sbyte, sbyte> advance)
    {
        if (count is < 1 or > ushort.MaxValue || width is not (1 or 2 or 4))
            throw new ArgumentOutOfRangeException();
        this.count = count;
        this.advance = advance;
        int islands = (count + Scene.IslandSize - 1) / Scene.IslandSize;
        ranges = new IslandRange[Math.Min(islands, width)];
        int offset = 0;
        for (int i = 0; i < ranges.Length; i++)
        {
            int end = Math.Min(count, (i + 1) * islands / ranges.Length * Scene.IslandSize);
            if (end <= offset || end > count || offset % Scene.IslandSize != 0 ||
                (end != count && end % Scene.IslandSize != 0))
                throw new InvalidOperationException("Invalid island extent");
            ranges[i] = new(offset, end - offset);
            offset = end;
        }
        if (offset != count) throw new InvalidOperationException("Incomplete island coverage");
        options = new ParallelOptions { MaxDegreeOfParallelism = Width, TaskScheduler = TaskScheduler.Default };
        intervals = new (long, long)[Width];
        run = RunRange;
    }

    public void Advance(Command next, bool observe = false)
    {
        if ((uint)next.Target >= count) throw new InvalidDataException("Unknown body");
        command = next;
        if (Width == 1) run(0);
        else Parallel.For(0, Width, options, run);
        if (!observe) return;

        int peak = 1;
        foreach (var interval in intervals)
        {
            int active = 0;
            foreach (var other in intervals)
                if (other.Start <= interval.Start && interval.Start < other.Stop)
                    active++;
            peak = Math.Max(peak, active);
        }
        PeakOverlap = Math.Max(PeakOverlap, peak);
        if (peak > 1) OverlapTicks++;
    }

    void RunRange(int index)
    {
        var range = ranges[index];
        int target = command.Target - range.Offset;
        bool containsTarget = (uint)target < range.Count;
        long start = Stopwatch.GetTimestamp();
        advance(range, containsTarget ? target : 0, containsTarget ? command.X : (sbyte)0,
            containsTarget ? command.Y : (sbyte)0);
        intervals[index] = (start, Stopwatch.GetTimestamp());
    }
}

internal static class WorkerComparison
{
    static readonly int[] Widths = [1, 2, 4];

    static Command[] Commands(int count, int ticks)
    {
        if (count is < 1 or > ushort.MaxValue || ticks < 1)
            throw new ArgumentOutOfRangeException();
        var commands = new Command[ticks];
        uint seed = Command.Seed;
        for (int i = 0; i < ticks; i++) commands[i] = Command.Next(ref seed, count);
        return commands;
    }

    public static void Check(int count, Stream output)
    {
        var commands = Commands(count, 128);
        var oracle = new Scene(count);
        var arms = Widths.Select(width =>
        {
            var managed = new Scene(count);
            var native = new NativeScene(count);
            oracle.Verify(managed);
            oracle.Verify(native.State);
            return (managed, native, managedWorkers: new IslandWorkers(count, width, managed.AdvanceRange),
                nativeWorkers: new IslandWorkers(count, width, native.AdvanceRange));
        }).ToArray();
        foreach (var command in commands)
        {
            CheckTick(command);
            oracle.WriteState(output, false);
        }

        // Exercise both sides of every possible interior partition boundary, plus the tail.
        // Large nonzero impulses make dropped and extra impulses visible to the oracle.
        foreach (var arm in arms)
        foreach (var range in arm.managedWorkers.Ranges[1..])
        {
            int boundary = range.Offset;
            CheckTick(new(boundary - 1, 127, -128));
            CheckTick(new(boundary, -128, 127));
        }
        CheckTick(new(count - 1, 127, 127));

        void CheckTick(Command command)
        {
            oracle.Advance(command.Target, command.X, command.Y);
            foreach (var arm in arms)
            {
                arm.managedWorkers.Advance(command);
                arm.nativeWorkers.Advance(command);
                oracle.Verify(arm.managed);
                oracle.Verify(arm.native.State);
            }
        }
    }

    public static void Measure(int count, int ticks, int samples)
    {
        if (samples < 1) throw new ArgumentOutOfRangeException(nameof(samples));
        var commands = Commands(count, ticks);
        var oracle = new Scene(count);
        foreach (var command in commands) oracle.Advance(command.Target, command.X, command.Y);
        using var digest = new MemoryStream();
        oracle.WriteState(digest, false);
        ulong hash = BinaryPrimitives.ReadUInt64LittleEndian(digest.GetBuffer());
        using var process = Process.GetCurrentProcess();
        Console.WriteLine("mode,sample,bodies,ticks,requested_workers,ranges,peak_overlap,overlap_ticks,wall_ns,cpu_100ns,managed_alloc_bytes,managed_live_estimate_bytes,rss_bytes,peak_rss_bytes,state_hash");
        for (int sample = -2; sample < samples; sample++)
        for (int offset = 0; offset < Widths.Length; offset++)
        {
            int width = Widths[(offset + sample + 3) % Widths.Length];
            for (int arm = 0; arm < 2; arm++)
            {
                bool useNative = ((arm + sample + offset) & 1) != 0;
                var managed = useNative ? null : new Scene(count);
                var native = useNative ? new NativeScene(count) : null;
                Action<IslandRange, int, sbyte, sbyte> advance = useNative ? native!.AdvanceRange : managed!.AdvanceRange;
                var workers = width == 1 ? null : new IslandWorkers(count, width, advance);

                long cpuStart = process.TotalProcessorTime.Ticks;
                long allocated = GC.GetTotalAllocatedBytes(precise: true);
                long start = Stopwatch.GetTimestamp();
                if (workers != null)
                    foreach (var command in commands) workers.Advance(command, observe: true);
                else if (useNative)
                    foreach (var command in commands) native!.Advance(command.Target, command.X, command.Y);
                else
                    foreach (var command in commands) managed!.Advance(command.Target, command.X, command.Y);
                long elapsed = Stopwatch.GetTimestamp() - start;
                allocated = GC.GetTotalAllocatedBytes(precise: true) - allocated;
                long cpu = process.TotalProcessorTime.Ticks - cpuStart;

                if (useNative) oracle.Verify(native!.State);
                else oracle.Verify(managed!);
                if (sample < 0) continue;
                process.Refresh();
                long ns = (long)((Int128)elapsed * 1000000000 / Stopwatch.Frequency);
                Console.WriteLine($"{(useNative ? "tower" : "dotnet")},{sample},{count},{ticks},{width},{workers?.Width ?? 1},{workers?.PeakOverlap ?? 1},{workers?.OverlapTicks ?? 0},{ns},{cpu},{allocated},{GC.GetTotalMemory(false)},{process.WorkingSet64},{process.PeakWorkingSet64},{hash:x16}");
            }
        }
    }
}
