using System;
using System.Globalization;
using System.IO;
using Unity.Burst;
using Unity.Collections;
using Unity.Entities;
using Unity.Jobs;
using Unity.Transforms;

namespace IntgineComparison
{
    public struct Part : IComponentData, IEnableableComponent
    {
        public int X;
        public Entity Peer;
    }

    public struct Marker : IComponentData { }

    [DisableAutoCreation]
    public partial class PrefabSum : SystemBase
    {
        public long Sum { get; private set; }

        [BurstCompile(CompileSynchronously = true)]
        private struct SumJob : IJob
        {
            [ReadOnly] public NativeArray<Entity> Enabled;
            [ReadOnly] public ComponentLookup<Part> Parts;
            [ReadOnly] public ComponentLookup<Parent> Parents;
            public NativeArray<long> Result;

            [BurstDiscard]
            private static void MarkManaged(ref bool managed) { managed = true; }

            public void Execute()
            {
                bool managed = false;
                MarkManaged(ref managed);
                if (managed) return;
                long sum = 0;
                foreach (var entity in Enabled)
                {
                    var cursor = entity;
                    int x = Parts[cursor].X;
                    while (Parents.HasComponent(cursor))
                    {
                        cursor = Parents[cursor].Value;
                        x += Parts[cursor].X;
                    }
                    sum += x;
                }
                Result[0] = sum;
                Result[1] = 1;
            }
        }

        protected override void OnUpdate()
        {
            using var query = EntityManager.CreateEntityQuery(ComponentType.ReadOnly<Part>());
            using var enabled = query.ToEntityArray(Allocator.TempJob);
            using var result = new NativeArray<long>(2, Allocator.TempJob);
            new SumJob
            {
                Enabled = enabled, Parts = GetComponentLookup<Part>(true),
                Parents = GetComponentLookup<Parent>(true), Result = result
            }.Schedule(Dependency).Complete();
            if (result[1] != 1) throw new InvalidOperationException("Expected Burst hierarchy sum");
            Sum = result[0];
        }
    }

    public static class PrefabCheck
    {
        private static void Require(bool ok, string operation)
        {
            if (!ok) throw new InvalidOperationException(operation);
        }

        private static long Batch(int count)
        {
            using var world = new World("Intgine prefab comparison");
            var manager = world.EntityManager;
            var sum = world.GetOrCreateSystemManaged<PrefabSum>();
            var outside = manager.CreateEntity();
            var archetype = manager.CreateArchetype(typeof(Prefab), typeof(Part));
            using var source = new NativeArray<Entity>(4, Allocator.Temp);
            manager.CreateEntity(archetype, source);
            int[] offsets = { 10, 2, -3, -5 };
            Entity[] peers = { source[3], outside, source[3], source[0] };
            for (int i = 0; i < source.Length; i++)
            {
                manager.SetComponentData(source[i], new Part { X = offsets[i], Peer = peers[i] });
                if (i != 0) manager.AddComponentData(source[i], new Parent { Value = source[i == 3 ? 1 : 0] });
            }
            manager.SetComponentEnabled<Part>(source[2], false);
            var group = manager.AddBuffer<LinkedEntityGroup>(source[0]);
            foreach (var node in source) group.Add(new LinkedEntityGroup { Value = node });

            var roots = new Entity[count];
            for (int i = 0; i < count; i++)
            {
                var root = manager.Instantiate(source[0]);
                // Copy handles before structural changes invalidate the group view.
                roots[i] = root;
                var clone = manager.GetBuffer<LinkedEntityGroup>(root);
                Require(clone.Length == source.Length && clone[0].Value == root, "group root");
                var left = clone[1].Value;
                var right = clone[2].Value;
                var leaf = clone[3].Value;
                Require(manager.GetComponentData<Parent>(left).Value == root &&
                    manager.GetComponentData<Parent>(right).Value == root &&
                    manager.GetComponentData<Parent>(leaf).Value == left, "clone parents");
                var rootPart = manager.GetComponentData<Part>(root);
                Require(rootPart.Peer == leaf && manager.GetComponentData<Part>(left).Peer == outside &&
                    manager.GetComponentData<Part>(right).Peer == leaf &&
                    manager.GetComponentData<Part>(leaf).Peer == root, "remapped peers");
                manager.AddComponent<Marker>(left);
                Require(manager.IsComponentEnabled<Part>(left) && !manager.IsComponentEnabled<Part>(right),
                    "inherited enable bits");
                manager.SetComponentEnabled<Part>(left, false);
                manager.SetComponentEnabled<Part>(right, true);
                rootPart.X += i;
                manager.SetComponentData(root, rootPart);
            }
            using var marked = manager.CreateEntityQuery(ComponentType.ReadOnly<Marker>());
            Require(marked.CalculateEntityCount() == count, "marker membership");
            Require(manager.GetComponentData<Part>(source[0]).X == 10 &&
                manager.IsComponentEnabled<Part>(source[1]) && !manager.IsComponentEnabled<Part>(source[2]),
                "independent source");
            manager.DestroyEntity(source[0]);
            using var active = manager.CreateEntityQuery(ComponentType.ReadOnly<Part>());
            Require(active.CalculateEntityCount() == count * 3, "active membership");
            sum.Update();
            long measured = sum.Sum;
            long n = count;
            Require(measured == 24 * n + 3 * n * (n - 1) / 2, "world position sum");
            foreach (var root in roots)
            {
                var left = manager.GetBuffer<LinkedEntityGroup>(root)[1].Value;
                manager.RemoveComponent<Marker>(left);
                Require(!manager.HasComponent<Marker>(left) && manager.GetComponentData<Part>(left).Peer == outside,
                    "removal preserves payload");
                manager.DestroyEntity(root);
            }
            Require(active.CalculateEntityCount() == 0 && marked.CalculateEntityCount() == 0, "teardown");
            manager.DestroyEntity(outside);
            return measured;
        }

        public static void Run()
        {
            string path = Environment.GetEnvironmentVariable("INTGINE_PREFAB_OUTPUT");
            if (string.IsNullOrEmpty(path) || File.Exists(path))
                throw new InvalidOperationException("Set INTGINE_PREFAB_OUTPUT to a new receipt path.");
            int[] counts = { 0, 1, 17, 1025 };
            var lines = new string[counts.Length];
            for (int i = 0; i < counts.Length; i++)
                lines[i] = Batch(counts[i]).ToString(CultureInfo.InvariantCulture);
            File.WriteAllLines(path, lines);
        }
    }
}
