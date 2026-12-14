using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
using UnityEngine.Profiling;
using Unity.Burst;
using Unity.Collections;
using Unity.Entities;
using Unity.Jobs;
using Unity.Jobs.LowLevel.Unsafe;
using UnityEditor;
using UnityEngine;
using Debug = UnityEngine.Debug;

public struct StableId : IComponentData { public int Value; }
public struct Position : IComponentData { public int X, Y; }
public struct Velocity : IComponentData { public int X, Y; }

[BurstCompile(CompileSynchronously = true, DisableSafetyChecks = false)]
public struct Advance : IJobChunk
{
    public ComponentTypeHandle<Position> Positions;
    [ReadOnly] public ComponentTypeHandle<Velocity> Velocities;
    [ReadOnly] public ComponentTypeHandle<StableId> Ids;

    public void Execute(in ArchetypeChunk chunk, int unfilteredChunkIndex, bool useEnabledMask,
        in Unity.Burst.Intrinsics.v128 chunkEnabledMask)
    {
        var positions = chunk.GetNativeArray(ref Positions);
        var velocities = chunk.GetNativeArray(ref Velocities);
        var ids = chunk.GetNativeArray(ref Ids);
        var rows = new ChunkEntityEnumerator(useEnabledMask, chunkEnabledMask, chunk.Count);
        while (rows.NextEntityIndex(out int row))
        {
            var position = positions[row];
            AdvanceRow(ref position, velocities[row], ids[row]);
            positions[row] = position;
        }
    }

    [BurstDiscard]
    private static void MarkManaged(ref int managed) => managed = 1;

    private static void AdvanceRow(ref Position position, in Velocity velocity, in StableId id)
    {
        int managed = 0;
        MarkManaged(ref managed);
        position.X += velocity.X + (id.Value & 1) + managed;
        position.Y += velocity.Y;
    }
}

public struct ChunkInterval
{
    public long Start, End;
    public uint Thread;
    public int Count;
}

[BurstCompile(CompileSynchronously = true, DisableSafetyChecks = false)]
public struct ObserveAdvance : IJobChunk
{
    public ComponentTypeHandle<Position> Positions;
    [ReadOnly] public ComponentTypeHandle<Velocity> Velocities;
    [ReadOnly] public ComponentTypeHandle<StableId> Ids;
    public NativeArray<ChunkInterval> Intervals;

    [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
    public delegate uint ThreadId();
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
    public delegate int Counter(out long timestamp);
    public FunctionPointer<ThreadId> GetThreadId;
    public FunctionPointer<Counter> GetCounter;

    public void Execute(in ArchetypeChunk chunk, int index, bool useEnabledMask,
        in Unity.Burst.Intrinsics.v128 enabledMask)
    {
        uint thread = GetThreadId.Invoke();
        GetCounter.Invoke(out long start);
        new Advance { Positions = Positions, Velocities = Velocities, Ids = Ids }
            .Execute(in chunk, index, useEnabledMask, in enabledMask);
        GetCounter.Invoke(out long end);
        Intervals[index] = new ChunkInterval { Start = start, End = end, Thread = thread, Count = chunk.Count };
    }
}

public static class EntityIteration
{
    [StructLayout(LayoutKind.Sequential)]
    private struct MemoryCounters
    {
        public uint Size, PageFaultCount;
        public UIntPtr PeakWorkingSet, WorkingSet, QuotaPeakPaged, QuotaPaged,
            QuotaPeakNonPaged, QuotaNonPaged, PagefileUsage, PeakPagefileUsage;
    }

    [DllImport("kernel32.dll")]
    private static extern IntPtr GetCurrentProcess();

    [DllImport("psapi.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static extern bool GetProcessMemoryInfo(IntPtr process, ref MemoryCounters counters, uint size);

    private static string Memory()
    {
        var counters = new MemoryCounters { Size = (uint)Marshal.SizeOf<MemoryCounters>() };
        if (!GetProcessMemoryInfo(GetCurrentProcess(), ref counters, counters.Size))
            throw new InvalidOperationException("GetProcessMemoryInfo failed");
        return $"process_working_set={counters.WorkingSet.ToUInt64()} process_peak_working_set={counters.PeakWorkingSet.ToUInt64()} unity_allocated={Profiler.GetTotalAllocatedMemoryLong()} unity_reserved={Profiler.GetTotalReservedMemoryLong()}";
    }

    private const int Steps = 32;
    private const int Samples = 9;

    public static void Run()
    {
        try
        {
            BurstCompiler.Options.EnableBurstCompilation = true;
            BurstCompiler.Options.EnableBurstSafetyChecks = true;
            BurstCompiler.Options.ForceEnableBurstSafetyChecks = true;
            Debug.Log($"ECS_CONFIG unity={Application.unityVersion} workers={JobsUtility.JobWorkerCount} timer_hz={Stopwatch.Frequency} safety=forced");
            int[] sizes = { 0, 1, 17, 1025, 65537 };
            long[] expected = { 0, -193, 21790, 9167285, 34423429379 };
            for (int i = 0; i < sizes.Length; i++)
            {
                Measure(sizes[i], expected[i], false);
                Measure(sizes[i], expected[i], true);
                Debug.Log($"ECS_AFTER_DISPOSE count={sizes[i]} {Memory()}");
            }
            Debug.Log("ECS_UNITY_PASS");
            EditorApplication.Exit(0);
        }
        catch (Exception error)
        {
            Debug.LogException(error);
            EditorApplication.Exit(1);
        }
    }

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool GetProcessAffinityMask(IntPtr process, out IntPtr mask, out IntPtr systemMask);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool SetProcessAffinityMask(IntPtr process, IntPtr mask);

    public static void RunPaired()
    {
        Process tower = null;
        try
        {
            BurstCompiler.Options.EnableBurstCompilation = true;
            BurstCompiler.Options.EnableBurstSafetyChecks = true;
            BurstCompiler.Options.ForceEnableBurstSafetyChecks = true;
            using var editor = Process.GetCurrentProcess();
            long mask = Convert.ToInt64(Environment.GetEnvironmentVariable("ECS_CORE_MASK"), 16);
            if (!SetProcessAffinityMask(editor.Handle, new IntPtr(mask)))
                throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
            int workers = int.Parse(Environment.GetEnvironmentVariable("TOWER_ECS_WORKERS"));
            int repeat = int.Parse(Environment.GetEnvironmentVariable("ECS_REPEAT"));
            if (JobsUtility.JobWorkerCount != workers)
                throw new InvalidOperationException("Unity worker count mismatch");
            var info = new ProcessStartInfo(Environment.GetEnvironmentVariable("ECS_TOWER_EXE"))
            {
                UseShellExecute = false, RedirectStandardInput = true, RedirectStandardOutput = true,
                CreateNoWindow = true
            };
            tower = Process.Start(info);
            if (!SetProcessAffinityMask(tower.Handle, new IntPtr(mask)))
                throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
            tower.StandardInput.AutoFlush = true;
            if (Read(tower) != Stopwatch.Frequency)
                throw new InvalidOperationException("Timer frequency mismatch");
            if (!GetProcessAffinityMask(editor.Handle, out var editorMask, out _) ||
                !GetProcessAffinityMask(tower.Handle, out var towerMask, out _))
                throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
            if (editorMask.ToInt64() != mask || towerMask.ToInt64() != mask)
                throw new InvalidOperationException("Windows did not apply the requested affinity to both processes");
            Debug.Log($"ECS_PAIR workers={workers} repeat={repeat} mask={mask:X} timer_hz={Stopwatch.Frequency} safety=forced editor_mask={editorMask.ToInt64():X} tower_mask={towerMask.ToInt64():X}");
            int[] sizes = { 0, 1, 17, 1025, 65537 };
            long[] expected = { 0, -193, 21790, 9167285, 34423429379 };
            for (int i = 0; i < sizes.Length; i++)
                Measure(sizes[i], expected[i], workers > 1, tower, repeat);
            if (Read(tower) != 0 || !tower.WaitForExit(10000) || tower.ExitCode != 0)
                throw new InvalidOperationException("Tower did not complete");
            Debug.Log("ECS_PAIRED_PASS");
            EditorApplication.Exit(0);
        }
        catch (Exception error)
        {
            if (tower != null && !tower.HasExited)
            {
                tower.Kill();
                tower.WaitForExit();
            }
            Debug.LogException(error);
            EditorApplication.Exit(1);
        }
        finally { tower?.Dispose(); }
    }

    private static long Read(Process tower) => long.Parse(tower.StandardOutput.ReadLine());

    private static void TowerSample(Process tower, int count, long expected, int sample)
    {
        tower.StandardInput.Write("x");
        if (sample < 0)
        {
            if (Read(tower) != -1) throw new InvalidOperationException("Tower warmup failed");
            return;
        }
        if (Read(tower) != count || Read(tower) != sample || Read(tower) != expected)
            throw new InvalidOperationException("Tower sample identity or checksum mismatch");
        Debug.Log($"ECS_TOWER count={count} sample={sample} checksum={expected} wall_ticks={Read(tower)} cpu_100ns={Read(tower)} process_working_set={Read(tower)} process_peak_working_set={Read(tower)}");
    }

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    private static extern IntPtr GetModuleHandle(string name);
    [DllImport("kernel32.dll", ExactSpelling = true)]
    private static extern IntPtr GetProcAddress(IntPtr module, string name);

    private static IntPtr TimingFunction(string name)
    {
        IntPtr pointer = GetProcAddress(GetModuleHandle("kernel32.dll"), name);
        if (pointer == IntPtr.Zero) throw new InvalidOperationException($"Missing timing function {name}");
        return pointer;
    }

    private static void Observe(EntityManager manager, EntityQuery query, int count, bool parallel)
    {
        using var intervals = new NativeArray<ChunkInterval>(query.CalculateChunkCount(), Allocator.TempJob);
        var job = new ObserveAdvance
        {
            Positions = manager.GetComponentTypeHandle<Position>(false),
            Velocities = manager.GetComponentTypeHandle<Velocity>(true),
            Ids = manager.GetComponentTypeHandle<StableId>(true),
            GetThreadId = new FunctionPointer<ObserveAdvance.ThreadId>(TimingFunction("GetCurrentThreadId")),
            GetCounter = new FunctionPointer<ObserveAdvance.Counter>(TimingFunction("QueryPerformanceCounter")),
            Intervals = intervals
        };
        JobHandle handle = parallel ? job.ScheduleParallel(query, default) : job.Schedule(query, default);
        handle.Complete();
        int covered = 0;
        for (int i = 0; i < intervals.Length; i++)
        {
            var interval = intervals[i];
            if (interval.Thread == 0 || interval.Start <= 0 || interval.End < interval.Start || interval.Count <= 0)
                throw new InvalidOperationException("Missing Burst callback interval");
            covered += interval.Count;
            Debug.Log($"ECS_TRACE arm=burst count={count} chunk={i} rows={interval.Count} thread={interval.Thread} start={interval.Start} end={interval.End}");
        }
        if (covered != count) throw new InvalidOperationException("Incomplete Burst callback coverage");
        Debug.Log($"ECS_TRACE_DONE arm=burst count={count} callbacks={intervals.Length}");
    }

    private static void Measure(int count, long expected, bool parallel, Process tower = null, int repeat = 0)
    {
        if (tower != null)
        {
            tower.StandardInput.Write("x");
            Debug.Log($"ECS_SETUP arm=tower count={count} setup_ticks={Read(tower)} query_ticks={Read(tower)}");
        }
        long setupStart = Stopwatch.GetTimestamp();
        using var process = Process.GetCurrentProcess();
        using var world = new World("EntityIteration");
        var manager = world.EntityManager;
        var archetype = manager.CreateArchetype(typeof(StableId), typeof(Position), typeof(Velocity));
        using var entities = new NativeArray<Entity>(count, Allocator.Persistent);
        manager.CreateEntity(archetype, entities);
        long queryStart = Stopwatch.GetTimestamp();
        using var query = manager.CreateEntityQuery(ComponentType.ReadOnly<StableId>(),
            ComponentType.ReadWrite<Position>(), ComponentType.ReadOnly<Velocity>());
        long queryEnd = Stopwatch.GetTimestamp();
        for (int id = 0; id < count; id++)
        {
            manager.SetComponentData(entities[id], new StableId { Value = id });
            manager.SetComponentData(entities[id], new Velocity
            {
                X = (id * 13 + 42) % 23 - 11,
                Y = (id * 17 + 42) % 29 - 14
            });
        }

        if (tower != null)
            Debug.Log($"ECS_SETUP arm=burst count={count} setup_ticks={queryStart - setupStart + Stopwatch.GetTimestamp() - queryEnd} query_ticks={queryEnd - queryStart}");

        for (int sample = -1; sample < (tower == null ? Samples : 11); sample++)
        {
            for (int id = 0; id < count; id++)
            {
                manager.SetComponentData(entities[id], new Position
                {
                    X = (id * 19 + 42) % 257 - 128,
                    Y = (id * 31 + 42) % 263 - 131
                });
            }

            bool towerFirst = ((sample + repeat) & 1) == 0;
            if (tower != null && towerFirst) TowerSample(tower, count, expected, sample);
            long cpu = process.TotalProcessorTime.Ticks;
            long allocated = GC.GetAllocatedBytesForCurrentThread();
            long start = Stopwatch.GetTimestamp();
            int steps = sample < 0 ? 4 : Steps;
            for (int step = 0; step < steps; step++)
            {
                var job = new Advance
                {
                    Positions = manager.GetComponentTypeHandle<Position>(false),
                    Velocities = manager.GetComponentTypeHandle<Velocity>(true),
                    Ids = manager.GetComponentTypeHandle<StableId>(true)
                };
                JobHandle handle = parallel ? job.ScheduleParallel(query, default) : job.Schedule(query, default);
                handle.Complete();
            }
            long elapsed = Stopwatch.GetTimestamp() - start;
            allocated = GC.GetAllocatedBytesForCurrentThread() - allocated;
            cpu = process.TotalProcessorTime.Ticks - cpu;
            if (sample < 0)
            {
                if (tower != null && !towerFirst) TowerSample(tower, count, expected, sample);
                continue;
            }

            long checksum = 0;
            for (int id = 0; id < count; id++)
            {
                int actualId = manager.GetComponentData<StableId>(entities[id]).Value;
                var position = manager.GetComponentData<Position>(entities[id]);
                int x = (id * 19 + 42) % 257 - 128 + Steps * ((id * 13 + 42) % 23 - 11 + (id & 1));
                int y = (id * 31 + 42) % 263 - 131 + Steps * ((id * 17 + 42) % 29 - 14);
                if (actualId != id || position.X != x || position.Y != y)
                    throw new InvalidOperationException($"incorrect state or managed fallback at ID {id}");
                checksum += (id + 1L) * (position.X + 3L * position.Y);
            }
            if (checksum != expected)
                throw new InvalidOperationException($"count {count}: expected {expected}, got {checksum}");

            Debug.Log($"ECS_SAMPLE count={count} parallel={parallel} sample={sample} checksum={checksum} wall_ticks={elapsed} cpu_100ns={cpu} caller_gc_bytes={allocated} {Memory()}");
            if (tower != null && !towerFirst) TowerSample(tower, count, expected, sample);
        }
        if (tower != null)
        {
            Observe(manager, query, count, parallel);
            tower.StandardInput.Write("x");
            long callbacks = Read(tower);
            long covered = 0;
            for (int i = 0; i < callbacks; i++)
            {
                long thread = Read(tower), start = Read(tower), end = Read(tower);
                long first = Read(tower), rows = Read(tower);
                if (thread <= 0 || start <= 0 || end < start || first != covered || rows <= 0)
                    throw new InvalidOperationException("Invalid Tower callback interval");
                covered += rows;
                Debug.Log($"ECS_TRACE arm=tower count={count} first={first} rows={rows} thread={thread} start={start} end={end}");
            }
            if (covered != count) throw new InvalidOperationException("Incomplete Tower callback coverage");
            Debug.Log($"ECS_TRACE_DONE arm=tower count={count} callbacks={callbacks} retained={Read(tower)} peak={Read(tower)}");
        }
    }
}
