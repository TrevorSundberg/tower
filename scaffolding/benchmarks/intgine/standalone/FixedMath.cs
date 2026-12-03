using System.Runtime.CompilerServices;

namespace IntgineComparison.Standalone;

public readonly record struct Fixed32(int Raw)
{
    public const int Unit = 1 << 16;
    public static Fixed32 operator *(Fixed32 a, Fixed32 b) =>
        new(unchecked((int)((long)a.Raw * b.Raw / Unit)));
    public static Fixed32 operator /(Fixed32 a, Fixed32 b) =>
        new(unchecked((int)((long)a.Raw * Unit / b.Raw)));
    public Fixed64 Widen() => new((long)Raw * Unit);
}

public readonly record struct Fixed64(long Raw)
{
    public const long Unit = 1L << 32;
    public static Fixed64 operator +(Fixed64 a, Fixed64 b) => new(unchecked(a.Raw + b.Raw));
    public static Fixed64 operator -(Fixed64 a, Fixed64 b) => new(unchecked(a.Raw - b.Raw));
    public static Fixed64 operator *(Fixed64 a, Fixed64 b) =>
        new(unchecked((long)((Int128)a.Raw * b.Raw / Unit)));
    public static Fixed64 operator /(Fixed64 a, Fixed64 b) =>
        new(unchecked((long)((Int128)a.Raw * Unit / b.Raw)));
    public Fixed64 ClampSpeed() => new(Math.Clamp(Raw, -Unit, Unit));
}

public readonly record struct Fixed64x3(Fixed64 X, Fixed64 Y, Fixed64 Z)
{
    public static Fixed64x3 operator +(Fixed64x3 a, Fixed64x3 b) => new(a.X + b.X, a.Y + b.Y, a.Z + b.Z);
    public static Fixed64x3 operator -(Fixed64x3 a, Fixed64x3 b) => new(a.X - b.X, a.Y - b.Y, a.Z - b.Z);
    public static Fixed64x3 operator *(Fixed64x3 a, Fixed64 scale) => new(a.X * scale, a.Y * scale, a.Z * scale);
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    internal Fixed64x3 DivideByPositiveInteger(int divisor)
    {
        if (divisor <= 0) throw new ArgumentOutOfRangeException(nameof(divisor));
        return new(new(X.Raw / divisor), new(Y.Raw / divisor), new(Z.Raw / divisor));
    }
    public Fixed64x3 ClampSpeed() => new(X.ClampSpeed(), Y.ClampSpeed(), Z.ClampSpeed());
}
