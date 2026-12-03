using System;
using System.Globalization;
using System.IO;
using Unity.Burst;
using Unity.Collections;
using Unity.Jobs;

// Copy into Assets/Editor on the detached reference project.
public static class PacketCodecCheck
{
    private const int WireSize = 7;

    private struct Packet
    {
        public byte Tag;
        public ushort Sequence;
        public uint Payload;

        public static Packet For(uint index) => new Packet
        {
            Tag = unchecked((byte)(254u + index)),
            Sequence = unchecked((ushort)(4660u + index)),
            Payload = unchecked(0x89abcdefu + index * 2654435761u)
        };

        public bool Matches(Packet other) =>
            Tag == other.Tag && Sequence == other.Sequence && Payload == other.Payload;
    }

    private static bool Encode(NativeArray<byte> wire, int start, int available, Packet value)
    {
        if (available < WireSize) return false;
        wire[start] = value.Tag;
        wire[start + 1] = unchecked((byte)value.Sequence);
        wire[start + 2] = (byte)(value.Sequence >> 8);
        for (int lane = 0; lane < sizeof(uint); lane++)
            wire[start + 3 + lane] = unchecked((byte)(value.Payload >> (8 * lane)));
        return true;
    }

    private static bool Decode(NativeArray<byte> wire, int start, int available, ref Packet result)
    {
        if (available < WireSize) return false;
        uint payload = 0;
        for (int lane = 0; lane < sizeof(uint); lane++)
            payload |= (uint)wire[start + 3 + lane] << (8 * lane);
        result = new Packet
        {
            Tag = wire[start],
            Sequence = (ushort)(wire[start + 1] | (wire[start + 2] << 8)),
            Payload = payload
        };
        return true;
    }

    [BurstCompile(CompileSynchronously = true)]
    private struct CheckBatch : IJob
    {
        public NativeArray<byte> Wire;
        public NativeArray<uint> Result;

        [BurstDiscard]
        private static void MarkManaged(ref bool managed) { managed = true; }

        public void Execute()
        {
            bool managed = false;
            MarkManaged(ref managed);
            if (managed) return;
            int length = Wire.Length - 2;
            var sentinel = Packet.For(1);
            var decoded = sentinel;
            var probe = Packet.For(0);
            for (int n = 0; n < WireSize && length >= WireSize; n++)
            {
                for (int i = 0; i < WireSize; i++) Wire[1 + i] = 165;
                if (Encode(Wire, 1, n, probe) || Decode(Wire, 1, n, ref decoded)) return;
                for (int i = 0; i < WireSize; i++)
                    if (Wire[1 + i] != 165) return;
                if (!decoded.Matches(sentinel)) return;
            }

            Wire[0] = Wire[length + 1] = 90;
            int count = length / WireSize;
            for (int i = 0; i < count; i++)
            {
                int offset = i * WireSize;
                if (!Encode(Wire, 1 + offset, length - offset, Packet.For((uint)i))) return;
            }
            uint hash = 2166136261u;
            for (int i = 1; i <= length; i++)
                hash = unchecked((hash ^ Wire[i]) * 16777619u);
            for (int i = 0; i < count; i++)
            {
                int offset = i * WireSize;
                if (!Decode(Wire, 1 + offset, length - offset, ref decoded)
                    || !decoded.Matches(Packet.For((uint)i))) return;
            }
            if (Wire[0] != 90 || Wire[length + 1] != 90) return;
            Result[0] = hash;
            Result[1] = 1;
        }
    }

    public static void Run()
    {
        string output = Environment.GetEnvironmentVariable("INTGINE_CODEC_OUTPUT");
        if (string.IsNullOrEmpty(output) || File.Exists(output))
            throw new InvalidOperationException("Set INTGINE_CODEC_OUTPUT to a new receipt path.");
        int[] counts = { 0, 1, 17, 1025, 65537 };
        var lines = new string[counts.Length];
        for (int i = 0; i < counts.Length; i++)
        {
            int count = counts[i];
            using var wire = new NativeArray<byte>(count * WireSize + 2, Allocator.TempJob);
            using var result = new NativeArray<uint>(2, Allocator.TempJob);
            new CheckBatch { Wire = wire, Result = result }.Schedule().Complete();
            if (result[1] != 1)
                throw new InvalidOperationException($"Burst, bounds or round-trip check failed at {count} records");
            lines[i] = result[0].ToString(CultureInfo.InvariantCulture);
        }
        File.WriteAllLines(output, lines);
    }
}
