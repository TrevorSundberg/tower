using System.Buffers.Binary;

namespace IntgineComparison.Standalone;

public sealed class Scene
{
    struct Body { public Fixed64x3 Position, Velocity; }
    readonly Body[] bodies;
    internal const int IslandSize = 16;
    const int SpringDivisor = 8, DragDivisor = 16;

    public Scene(int count)
    {
        if (count is < 1 or > ushort.MaxValue) throw new ArgumentOutOfRangeException(nameof(count));
        bodies = new Body[count];
        uint seed = 42;
        Fixed64 NextAxis()
        {
            seed = unchecked(seed * 1664525 + 1013904223);
            return new Fixed32(((int)(seed >> 16) - 32768) * 16).Widen();
        }
        for (int i = 0; i < count; ++i)
            bodies[i].Position = new(NextAxis(), NextAxis(), NextAxis());
    }

    public void Advance(int target, sbyte dx, sbyte dy)
    {
        if ((uint)target >= bodies.Length) throw new InvalidDataException("Unknown body");
        AdvanceRange(new(0, bodies.Length), target, dx, dy);
    }

    internal void AdvanceRange(IslandRange range, int target, sbyte dx, sbyte dy)
    {
        static Fixed64 Impulse(int v) => new Fixed32(v * 1024).Widen();
        bodies[range.Offset + target].Velocity += new Fixed64x3(Impulse(dx), Impulse(dy), Impulse(-dx - dy));
        for (int start = range.Offset; start < range.End; start += IslandSize)
        {
            int end = Math.Min(start + IslandSize, range.End);
            for (int i = start; i < end; ++i)
            {
                int prev = i == start ? end - 1 : i - 1;
                int next = i + 1 == end ? start : i + 1;
                ref Body body = ref bodies[i];
                var stretch = (bodies[prev].Position - body.Position) + (bodies[next].Position - body.Position);
                var spring = stretch.DivideByPositiveInteger(SpringDivisor);
                var drag = body.Velocity.DivideByPositiveInteger(DragDivisor);
                body.Velocity = (body.Velocity + (spring - drag)).ClampSpeed();
            }
        }
        for (int i = range.Offset; i < range.End; ++i) bodies[i].Position += bodies[i].Velocity;
    }

    internal void Verify(Scene other) =>
        Verify(System.Runtime.InteropServices.MemoryMarshal.Cast<Body, long>(other.bodies.AsSpan()));

    public void WriteState(Stream output, bool full)
    {
        ulong hash = 14695981039346656037;
        foreach (ref readonly var body in bodies.AsSpan())
        {
            Visit(body.Position);
            Visit(body.Velocity);
        }
        WriteWord(output, hash);

        void Visit(Fixed64x3 lanes) { Axis(lanes.X); Axis(lanes.Y); Axis(lanes.Z); }
        void Axis(Fixed64 value)
        {
            var word = unchecked((ulong)value.Raw);
            if (full) WriteWord(output, word);
            hash = unchecked((hash ^ word) * 1099511628211);
        }
    }

    public void Verify(ReadOnlySpan<long> words)
    {
        int i = 0;
        foreach (ref readonly var body in bodies.AsSpan())
        {
            if (!Matches(body.Position, words.Slice(i, 3)) || !Matches(body.Velocity, words.Slice(i + 3, 3)))
                throw new InvalidDataException($"Native position or velocity differs at body {i / 6}");
            i += 6;
        }
        if (i != words.Length) throw new InvalidDataException("Unexpected native state length");
    }

    static bool Matches(Fixed64x3 vector, ReadOnlySpan<long> words) =>
        vector.X.Raw == words[0] && vector.Y.Raw == words[1] && vector.Z.Raw == words[2];

    static void WriteWord(Stream output, ulong word)
    {
        Span<byte> bytes = stackalloc byte[sizeof(ulong)];
        BinaryPrimitives.WriteUInt64LittleEndian(bytes, word);
        output.Write(bytes);
    }
}
