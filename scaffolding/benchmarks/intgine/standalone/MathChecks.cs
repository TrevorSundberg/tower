namespace IntgineComparison.Standalone;

internal static class MathChecks
{
    public static void WriteVectors()
    {
        long[] edges = [long.MinValue, long.MinValue + 1, -2 * Fixed64.Unit - 1,
            -Fixed64.Unit, -65537, -1, 0, 1, 65535, 65536, Fixed64.Unit - 1,
            Fixed64.Unit, Fixed64.Unit + 1, long.MaxValue - 1, long.MaxValue];
        foreach (long a in edges)
        {
            CheckSpringFactors(a);
            foreach (long b in edges)
                Pair(a, b);
        }
        ulong seed = 42;
        for (int i = 0; i < 1024; i++)
        {
            long a = Next();
            CheckSpringFactors(a);
            Pair(a, Next());
        }
        long Next()
        {
            seed = unchecked(seed * 6364136223846793005UL + 1442695040888963407UL);
            return unchecked((long)seed);
        }
    }

    static void CheckSpringFactors(long raw)
    {
        var vector = new Fixed64x3(new(raw), new(~raw), new(unchecked(-raw)));
        foreach (int divisor in (ReadOnlySpan<int>)[8, 16])
        {
            var factor = new Fixed64(Fixed64.Unit / divisor);
            if (vector.DivideByPositiveInteger(divisor) != vector * factor)
                throw new InvalidDataException($"Fixed64x3 differs for raw {raw}, divisor {divisor}");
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
