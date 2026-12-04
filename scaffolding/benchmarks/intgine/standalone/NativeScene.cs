using System.Runtime.InteropServices;

namespace IntgineComparison.Standalone;

internal sealed unsafe class NativeScene
{
    const string Library = "intgine_fixture";
    const long Guard = 0x6701020304050607;
    readonly long[] storage;
    readonly uint count;

    [DllImport(Library, CallingConvention = CallingConvention.Cdecl, EntryPoint = "intgine_fixture_v1_words")]
    static extern nuint Words(uint bodies);

    [DllImport(Library, CallingConvention = CallingConvention.Cdecl, EntryPoint = "intgine_fixture_v1_init")]
    static extern int Init(long* state, nuint words, uint bodies);

    [DllImport(Library, CallingConvention = CallingConvention.Cdecl, EntryPoint = "intgine_fixture_v1_tick")]
    static extern int Tick(long* state, nuint words, uint bodies, uint target, int dx, int dy);

    public NativeScene(int bodies)
    {
        count = checked((uint)bodies);
        nuint words = Words(count);
        if (words == 0 || words != (nuint)bodies * 6) throw new ArgumentOutOfRangeException(nameof(bodies));
        storage = new long[checked((int)words + 2)];
        storage[0] = storage[^1] = Guard;
        fixed (long* data = &storage[1])
        {
            if (Init(data, words - 1, count) != 0 || Init(data, words, count) != 1)
                throw new InvalidOperationException("Native storage size check failed");
        }
    }

    public void Advance(int target, sbyte dx, sbyte dy)
    {
        fixed (long* data = &storage[1])
            if (Tick(data, (nuint)storage.Length - 2, count, checked((uint)target), dx, dy) != 1)
                throw new InvalidDataException("Native scene rejected tick");
    }

    internal void AdvanceRange(IslandRange range, int target, sbyte dx, sbyte dy)
    {
        int start = checked(1 + range.Offset * 6);
        int words = checked(range.Count * 6);
        var slice = storage.AsSpan(1, storage.Length - 2).Slice(start - 1, words);
        fixed (long* data = slice)
            if (Tick(data, (nuint)words, (uint)range.Count, (uint)target, dx, dy) != 1)
                throw new InvalidDataException("Native scene rejected range tick");
    }

    public ReadOnlySpan<long> State
    {
        get
        {
            if (storage[0] != Guard || storage[^1] != Guard)
                throw new InvalidOperationException("Native scene crossed its storage bounds");
            return storage.AsSpan(1, storage.Length - 2);
        }
    }
}
