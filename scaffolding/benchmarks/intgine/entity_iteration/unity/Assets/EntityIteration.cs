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

    private static void Measure(int count, long expected, bool parallel)
    {
        using var process = Process.GetCurrentProcess();
        using var world = new World("EntityIteration");
        var manager = world.EntityManager;
        var archetype = manager.CreateArchetype(typeof(StableId), typeof(Position), typeof(Velocity));
        using var entities = new NativeArray<Entity>(count, Allocator.Persistent);
        manager.CreateEntity(archetype, entities);
        using var query = manager.CreateEntityQuery(ComponentType.ReadOnly<StableId>(),
            ComponentType.ReadWrite<Position>(), ComponentType.ReadOnly<Velocity>());
        for (int id = 0; id < count; id++)
        {
            manager.SetComponentData(entities[id], new StableId { Value = id });
            manager.SetComponentData(entities[id], new Velocity
            {
                X = (id * 13 + 42) % 23 - 11,
                Y = (id * 17 + 42) % 29 - 14
            });
        }

        for (int sample = -1; sample < Samples; sample++)
        {
            for (int id = 0; id < count; id++)
            {
                manager.SetComponentData(entities[id], new Position
                {
                    X = (id * 19 + 42) % 257 - 128,
                    Y = (id * 31 + 42) % 263 - 131
                });
            }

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
                continue;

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
        }
    }
}
