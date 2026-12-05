using Unity.Burst;
using Unity.Collections;
using Unity.Jobs;
using Unity.Mathematics;
public static class PhysicsCheck
{
    public struct Body { public int2 P, V; }
    [BurstDiscard]
    static void MarkManaged(ref bool managed) => managed = true;
    [BurstCompile(CompileSynchronously = true)]
    public struct Springs : IJobParallelFor
    {
        [ReadOnly] public NativeArray<Body> Old;
        [WriteOnly] public NativeArray<Body> Next;
        static int Velocity(int left, int pos, int right, int vel) => unchecked((int)(
            (long)vel * 3 / 4 + ((long)left - pos) / 8 + ((long)right - pos) / 8));
        public void Execute(int i)
        {
            bool managed = false;
            MarkManaged(ref managed);
            if (managed) return;
            var body = Old[i];
            var left = Old[math.max(0, i - 1)].P;
            var right = Old[math.min(Old.Length - 1, i + 1)].P;
            var v = new int2(Velocity(left.x, body.P.x, right.x, body.V.x),
                             Velocity(left.y, body.P.y, right.y, body.V.y));
            Next[i] = new Body { P = body.P + v, V = v };
        }
    }
}
