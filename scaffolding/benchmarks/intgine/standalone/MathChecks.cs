namespace IntgineComparison.Standalone;

internal static class MathChecks
{
    public static void WriteVectors()
    {
        long[] edges = [long.MinValue, long.MinValue + 1, -2 * Fixed64.Unit - 1,
            -Fixed64.Unit, -65537, -1, 0, 1, 65535, 65536, Fixed64.Unit - 1,
            Fixed64.Unit, Fixed64.Unit + 1, long.MaxValue - 1, long.MaxValue];
        foreach (long a in edges)
            foreach (long b in edges)
                Pair(a, b);
        ulong seed = 42;
        for (int i = 0; i < 1024; i++) Pair(Next(), Next());
        long Next()
        {
            seed = unchecked(seed * 6364136223846793005UL + 1442695040888963407UL);
            return unchecked((long)seed);
        }
    }

    private static void Pair(long left, long right)
    {
        Fixed64 a = new(left), b = new(right);
        Fixed32 c = new(unchecked((int)left)), d = new(unchecked((int)right));
        Console.WriteLine((a * b).Raw);
        if (b.Raw != 0) Console.WriteLine((a / b).Raw);
        Console.WriteLine((c * d).Raw);
        if (d.Raw != 0) Console.WriteLine((c / d).Raw);
    }
}
