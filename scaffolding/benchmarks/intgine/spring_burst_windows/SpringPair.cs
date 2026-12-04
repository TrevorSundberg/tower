using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using Unity.Burst;
using Unity.Collections;
using Unity.Collections.LowLevel.Unsafe;
using Unity.Jobs;
using UnityEditor;
using UnityEngine;
using Debug = UnityEngine.Debug;

[BurstCompile(CompileSynchronously = true, DisableSafetyChecks = false)]
public struct SpringTick : IJob
{
    public NativeArray<long> State;
    public int Count, Target, X, Y;
    public NativeArray<int> Managed;

    [BurstDiscard]
    static void MarkManaged(ref int value) => value = 1;

    public void Execute()
    {
        int managed = 0;
        MarkManaged(ref managed);
        Managed[0] = managed;
        const long unit = 1L << 32;
        State[1 + Target * 6 + 3] += (long)X << 26;
        State[1 + Target * 6 + 4] += (long)Y << 26;
        State[1 + Target * 6 + 5] += (long)(-X - Y) << 26;
        for (int first = 0; first < Count; first += 16)
        {
            int end = Math.Min(first + 16, Count);
            for (int body = first; body < end; body++)
            {
                int prev = body == first ? end - 1 : body - 1;
                int next = body + 1 == end ? first : body + 1;
                for (int lane = 0; lane < 3; lane++)
                {
                    int p = 1 + body * 6 + lane;
                    long stretch = (State[1 + prev * 6 + lane] - State[p])
                        + (State[1 + next * 6 + lane] - State[p]);
                    long v = State[p + 3];
                    State[p + 3] = Math.Max(-unit, Math.Min(unit, v + (stretch / 8 - v / 16)));
                }
            }
        }
        for (int body = 0; body < Count; body++)
            for (int lane = 0; lane < 3; lane++)
            {
                int p = 1 + body * 6 + lane;
                State[p] += State[p + 3];
            }
    }
}

// This job borrows one aligned payload from a live, exclusive serial owner.
// Only accesses through State bypass NativeArray payload checks.
[BurstCompile(CompileSynchronously = true, DisableSafetyChecks = false)]
public unsafe struct BoundedSpringTick : IJob
{
    [NativeDisableUnsafePtrRestriction] public long* State;
    public ulong Words;
    public uint Count, Target;
    public int X, Y;
    public NativeArray<int> Status;

    [BurstDiscard]
    static void MarkManaged(ref int value) => value = 1;

    public void Execute()
    {
        int managed = 0;
        MarkManaged(ref managed);
        Status[0] = managed;
        Status[1] = 0;
        if (State == null || ((ulong)State & 7) != 0 || Count == 0 ||
            Count > 65535 || Words < (ulong)Count * 6 || Target >= Count ||
            X < -128 || X > 127 || Y < -128 || Y > 127)
            return;
        int count = (int)Count;
        int target = (int)Target;
        const long unit = 1L << 32;
        State[target * 6 + 3] += (long)X << 26;
        State[target * 6 + 4] += (long)Y << 26;
        State[target * 6 + 5] += (long)(-X - Y) << 26;
        for (int first = 0; first < count; first += 16)
        {
            int end = Math.Min(first + 16, count);
            for (int body = first; body < end; body++)
            {
                int prev = body == first ? end - 1 : body - 1;
                int next = body + 1 == end ? first : body + 1;
                for (int lane = 0; lane < 3; lane++)
                {
                    int p = body * 6 + lane;
                    long stretch = (State[prev * 6 + lane] - State[p])
                        + (State[next * 6 + lane] - State[p]);
                    long v = State[p + 3];
                    State[p + 3] = Math.Max(-unit, Math.Min(unit, v + (stretch / 8 - v / 16)));
                }
            }
        }
        for (int body = 0; body < count; body++)
            for (int lane = 0; lane < 3; lane++)
            {
                int p = body * 6 + lane;
                State[p] += State[p + 3];
            }
        Status[1] = 1;
    }
}

public static unsafe class SpringPair
{
    const int Ticks = 128, Samples = 11;
    const long Guard = 0x6701020304050607;
    const string Library = "intgine_fixture";

    [DllImport(Library, CallingConvention = CallingConvention.Cdecl, EntryPoint = "intgine_fixture_v1_words")]
    static extern UIntPtr Words(uint bodies);

    [DllImport(Library, CallingConvention = CallingConvention.Cdecl, EntryPoint = "intgine_fixture_v1_init")]
    static extern int Init(long* state, UIntPtr words, uint bodies);

    [DllImport(Library, CallingConvention = CallingConvention.Cdecl, EntryPoint = "intgine_fixture_v1_tick")]
    static extern int Tick(long* state, UIntPtr words, uint bodies, uint target, int x, int y);

    [StructLayout(LayoutKind.Sequential)]
    struct MemoryCounters
    {
        public uint Size, PageFaults;
        public UIntPtr PeakWorkingSet, WorkingSet, QuotaPeakPaged, QuotaPaged,
            QuotaPeakNonPaged, QuotaNonPaged, PagefileUsage, PeakPagefileUsage;
    }

    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentThread();
    [DllImport("kernel32.dll")]
    static extern bool GetThreadTimes(IntPtr thread, out long creation, out long exit, out long kernel, out long user);
    [DllImport("kernel32.dll")]
    static extern bool GetProcessAffinityMask(IntPtr process, out UIntPtr affinity, out UIntPtr system);
    [DllImport("psapi.dll")]
    static extern bool GetProcessMemoryInfo(IntPtr process, ref MemoryCounters counters, uint size);

    [DllImport("kernel32.dll")]
    static extern bool GetProcessTimes(IntPtr process, out long creation, out long exit, out long kernel, out long user);

    static long ProcessCpu()
    {
        if (!GetProcessTimes(GetCurrentProcess(), out _, out _, out long kernel, out long user))
            throw new InvalidOperationException("GetProcessTimes failed");
        return kernel + user;
    }

    static long ThreadCpu()
    {
        if (!GetThreadTimes(GetCurrentThread(), out _, out _, out long kernel, out long user))
            throw new InvalidOperationException("GetThreadTimes failed");
        return kernel + user;
    }

    public static void Run()
    {
        try
        {
            bool bounded = Environment.GetEnvironmentVariable("SPRING_MODE") == "bounded";
            if (!bounded)
            {
                BurstCompiler.Options.EnableBurstCompilation = true;
                BurstCompiler.Options.EnableBurstSafetyChecks = true;
                BurstCompiler.Options.ForceEnableBurstSafetyChecks = true;
            }
            if (!GetProcessAffinityMask(GetCurrentProcess(), out var affinity, out _)) throw new InvalidOperationException("GetProcessAffinityMask failed");
            Debug.Log($"SPRING_OPTIONS enabled={BurstCompiler.Options.EnableBurstCompilation} safety={BurstCompiler.Options.EnableBurstSafetyChecks} forced={BurstCompiler.Options.ForceEnableBurstSafetyChecks}");
            Debug.Log($"SPRING_CONFIG unity={Application.unityVersion} affinity=0x{affinity.ToUInt64():x} hz={Stopwatch.Frequency} safety={(bounded ? "editor-default" : "forced")} mode={(bounded ? "bounded-job" : "checked-job")}");
            string[] oracle = File.ReadAllLines(Environment.GetEnvironmentVariable("SPRING_ORACLE"));
            int[] sizes = { 17, 1025, 16385 };
            foreach (int count in sizes)
                Measure(count, oracle, false, bounded);
            Debug.Log("SPRING_QUALIFIED");
            foreach (int count in sizes)
                Measure(count, oracle, true, bounded);
            Debug.Log("SPRING_PASS");
            EditorApplication.Exit(0);
        }
        catch (Exception error)
        {
            Debug.LogException(error);
            EditorApplication.Exit(1);
        }
    }

    static void Measure(int count, string[] oracle, bool timing, bool bounded)
    {
        int length = checked(count * 6 + 2);
        var words = Words((uint)count);
        if (words.ToUInt64() != (ulong)(length - 2))
            throw new InvalidOperationException("ABI extent mismatch");
        using var burst = new NativeArray<long>(length, Allocator.Persistent);
        using var tower = new NativeArray<long>(length, Allocator.Persistent);
        using var managed = new NativeArray<int>(bounded ? 2 : 1, Allocator.Persistent);
        long* native = (long*)tower.GetUnsafePtr() + 1;
        long* payload = (long*)burst.GetUnsafePtr() + 1;
        var commands = new (int Target, int X, int Y)[Ticks];
        if (bounded)
            ReadCommands(false, commands);
        else
        {
            uint seed = 0x31415926;
            for (int i = 0; i < commands.Length; i++)
            {
                seed = unchecked(seed * 1664525 + 1013904223);
                commands[i] = ((int)(seed % (uint)count), unchecked((sbyte)(seed >> 24)), unchecked((sbyte)(seed >> 16)));
            }
        }
        // Preserve all seeded commands and qualify tail impulses in a separate replay.
        int oracleOffset = count == 17 ? 0 : count == 1025 ? 2 * Ticks : 4 * Ticks;
        if (!timing)
        {
            Reset();
            if (bounded)
                MakeBounded(payload, words.ToUInt64(), (uint)count, commands[0]).Execute();
            else
                MakeJob(commands[0]).Execute();
            if (managed[0] != 1)
                throw new InvalidOperationException("Managed negative control did not fire");
            Debug.Log($"SPRING_MANAGED_CONTROL,{count},1");
            if (bounded)
            {
                Reset();
                CheckRefusals();
            }
            Verify(false);
            Verify(true);
            return;
        }
        ulong expected = Convert.ToUInt64(oracle[oracleOffset + Ticks - 1], 16);
        for (int sample = -2; sample < Samples; sample++)
        {
            Reset();
            for (int arm = 0; arm < 2; arm++)
            {
                bool useTower = ((arm + sample) & 1) != 0;
                long cpu = ProcessCpu();
                long threadCpu = ThreadCpu();
                long allocated = GC.GetAllocatedBytesForCurrentThread();
                long start = Stopwatch.GetTimestamp();
                if (useTower)
                    foreach (var command in commands) RunTower(command);
                else if (bounded)
                    foreach (var command in commands) RunBounded(command);
                else
                    foreach (var command in commands) RunBurst(command);
                long wall = Stopwatch.GetTimestamp() - start;
                allocated = GC.GetAllocatedBytesForCurrentThread() - allocated;
                cpu = ProcessCpu() - cpu;
                threadCpu = ThreadCpu() - threadCpu;
                var memory = new MemoryCounters { Size = (uint)Marshal.SizeOf<MemoryCounters>() };
                if (!GetProcessMemoryInfo(GetCurrentProcess(), ref memory, memory.Size))
                    throw new InvalidOperationException("GetProcessMemoryInfo failed");
                if (sample >= 0)
                    Debug.Log($"SPRING_SAMPLE,{count},{sample},{arm},{(useTower ? "tower" : bounded ? "burst-bounded-job" : "burst")},{wall},{cpu},{threadCpu},{allocated},{memory.WorkingSet.ToUInt64()},{memory.PeakWorkingSet.ToUInt64()},{UnityEngine.Profiling.Profiler.GetTotalAllocatedMemoryLong()}");
            }
            CheckEqual();
            if (Hash() != expected)
                throw new InvalidOperationException("Timed state differs from qualified final state");
        }

        void ReadCommands(bool tail, (int Target, int X, int Y)[] destination)
        {
            string directory = Path.GetDirectoryName(Environment.GetEnvironmentVariable("SPRING_ORACLE"));
            using var input = new BinaryReader(File.OpenRead(Path.Combine(directory,
                $"{count}-{(tail ? "tail" : "seeded")}.in")));
            if (input.BaseStream.Length != 3 + 4 * Ticks)
                throw new InvalidOperationException("Unexpected command stream extent");
            input.BaseStream.Position = 3;
            for (int i = 0; i < destination.Length; i++)
                destination[i] = (input.ReadUInt16(), input.ReadSByte(), input.ReadSByte());
        }

        BoundedSpringTick MakeBounded(long* pointer, ulong extent, uint bodies,
            (int Target, int X, int Y) command) => new BoundedSpringTick
        {
            State = pointer, Words = extent, Count = bodies, Target = (uint)command.Target,
            X = command.X, Y = command.Y, Status = managed
        };

        void RunBounded((int Target, int X, int Y) command)
        {
            MakeBounded(payload, words.ToUInt64(), (uint)count, command).Run();
            if (managed[1] != 1)
                throw new InvalidOperationException("Bounded Burst rejected command");
        }

        void CheckRefusals()
        {
            var original = tower.ToArray();
            Reject(original, "extent-minus-one", payload, words.ToUInt64() - 1, (uint)count, commands[0]);
            Reject(original, "misaligned", (long*)((byte*)payload + 1), words.ToUInt64(), (uint)count, commands[0]);
            Reject(original, "null", null, words.ToUInt64(), (uint)count, commands[0]);
            Reject(original, "zero-count", payload, words.ToUInt64(), 0, commands[0]);
            Reject(original, "oversized-count", payload, words.ToUInt64(), 65536, commands[0]);
            Reject(original, "target-minus-one", payload, words.ToUInt64(), (uint)count, (-1, 0, 0));
            Reject(original, "target-at-count", payload, words.ToUInt64(), (uint)count, (count, 0, 0));
            Reject(original, "x-below", payload, words.ToUInt64(), (uint)count, (0, -129, 0));
            Reject(original, "x-above", payload, words.ToUInt64(), (uint)count, (0, 128, 0));
            Reject(original, "y-below", payload, words.ToUInt64(), (uint)count, (0, 0, -129));
            Reject(original, "y-above", payload, words.ToUInt64(), (uint)count, (0, 0, 128));
        }

        void Reject(long[] original, string name, long* pointer, ulong extent, uint bodies,
            (int Target, int X, int Y) command)
        {
            MakeBounded(pointer, extent, bodies, command).Run();
            long* towerPointer = pointer == null ? null : (long*)((byte*)native + ((byte*)pointer - (byte*)payload));
            if (managed[1] != 0 || Tick(towerPointer, (UIntPtr)extent, bodies,
                (uint)command.Target, command.X, command.Y) != 0)
                throw new InvalidOperationException($"Invalid command accepted: {name}");
            CheckEqual();
            for (int i = 0; i < length; i++)
                if (tower[i] != original[i])
                    throw new InvalidOperationException($"Refusal changed word {i}: {name}");
            Debug.Log($"SPRING_REFUSAL,{count},{name}");
        }

        void Reset()
        {
            var burstState = burst;
            var towerState = tower;
            burstState[0] = burstState[length - 1] = Guard;
            towerState[0] = towerState[length - 1] = Guard;
            if (Init(native, (UIntPtr)(length - 3), (uint)count) != 0
                || Init(native, words, (uint)count) != 1)
                throw new InvalidOperationException("ABI initialization extent check failed");
            uint initial = 42;
            for (int body = 0; body < count; body++)
                for (int lane = 0; lane < 6; lane++)
                {
                    long value = 0;
                    if (lane < 3)
                    {
                        initial = unchecked(initial * 1664525 + 1013904223);
                        value = ((long)(initial >> 16) - 32768) << 20;
                    }
                    burstState[1 + body * 6 + lane] = value;
                }
            CheckEqual(false);
        }

        SpringTick MakeJob((int Target, int X, int Y) cmd) =>
            new SpringTick { State = burst, Count = count, Target = cmd.Target, X = cmd.X, Y = cmd.Y, Managed = managed };

        void RunBurst((int Target, int X, int Y) cmd) => MakeJob(cmd).Run();

        void RunTower((int Target, int X, int Y) cmd)
        {
            if (Tick(native, words, (uint)count, (uint)cmd.Target, cmd.X, cmd.Y) != 1)
                throw new InvalidOperationException("ABI rejected command");
        }

        void CheckEqual(bool checkSentinel = true)
        {
            if ((checkSentinel && managed[0] != 0) || burst[0] != Guard || tower[0] != Guard ||
                burst[length - 1] != Guard || tower[length - 1] != Guard)
                throw new InvalidOperationException("Managed fallback or damaged guard");
            for (int i = 1; i < length - 1; i++)
                if (burst[i] != tower[i])
                    throw new InvalidOperationException($"count={count} body={(i - 1) / 6} lane={(i - 1) % 6} burst={burst[i]} tower={tower[i]}");
        }

        ulong Hash()
        {
            ulong hash = 14695981039346656037UL;
            for (int i = 1; i < length - 1; i++)
                hash = unchecked((hash ^ (ulong)tower[i]) * 1099511628211UL);
            return hash;
        }

        void Verify(bool tail)
        {
            Reset();
            var stream = commands;
            if (bounded && tail)
            {
                stream = new (int Target, int X, int Y)[Ticks];
                ReadCommands(true, stream);
            }
            for (int tick = 0; tick < Ticks; tick++)
            {
                var command = stream[tick];
                if (!bounded && tail && tick == 0) command = (count - 2, 127, -128);
                if (!bounded && tail && tick == 1) command = (count - 1, -128, 127);
                if (bounded) RunBounded(command);
                else RunBurst(command);
                RunTower(command);
                CheckEqual();
                string hash = Hash().ToString("x16");
                if (hash != oracle[oracleOffset + (tail ? Ticks : 0) + tick])
                    throw new InvalidOperationException($"Standalone checksum differs: {count},{tail},{tick},{hash}");
                Debug.Log($"SPRING_HASH,{count},{tail},{tick},{hash}");
            }

        }
    }
}
