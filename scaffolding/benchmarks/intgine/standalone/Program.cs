using System.Buffers.Binary;
using IntgineComparison.Standalone;

using var input = new BufferedStream(Console.OpenStandardInput());
using var output = new BufferedStream(Console.OpenStandardOutput());

if (args is ["generate", var bodies, var duration, var trace])
{
    int count = int.Parse(bodies), ticks = int.Parse(duration), mode = int.Parse(trace);
    if (count is < 1 or > ushort.MaxValue || ticks < 0 || mode is < 0 or > 1)
        throw new ArgumentOutOfRangeException(nameof(args));
    Span<byte> header = stackalloc byte[3];
    BinaryPrimitives.WriteUInt16LittleEndian(header, (ushort)count);
    header[2] = (byte)mode;
    output.Write(header);
    uint seed = Command.Seed;
    Span<byte> command = stackalloc byte[4];
    for (int tick = 0; tick < ticks; ++tick)
    {
        var next = Command.Next(ref seed, count);
        BinaryPrimitives.WriteUInt16LittleEndian(command, checked((ushort)next.Target));
        command[2] = unchecked((byte)next.X);
        command[3] = unchecked((byte)next.Y);
        output.Write(command);
    }
}
else if (args is ["measure", var size, var steps, var samples])
{
    Measure.Run(int.Parse(size), int.Parse(steps), int.Parse(samples));
}
else if (args is ["workers-check", var checkSize])
{
    WorkerComparison.Check(int.Parse(checkSize), output);
}
else if (args is ["workers-measure", var workerSize, var workerSteps, var workerSamples])
{
    WorkerComparison.Measure(int.Parse(workerSize), int.Parse(workerSteps), int.Parse(workerSamples));
}
else if (args is ["math"])
{
    MathChecks.WriteVectors();
}
else if (args.Length == 0 || args is ["native-check"])
{
    Span<byte> header = stackalloc byte[3];
    input.ReadExactly(header);
    if (header[2] > 1) throw new InvalidDataException("Invalid output mode");
    int count = BinaryPrimitives.ReadUInt16LittleEndian(header);
    var scene = new Scene(count);
    var native = args.Length == 0 ? null : new NativeScene(count);
    if (native != null) scene.Verify(native.State);
    Span<byte> command = stackalloc byte[4];
    while (true)
    {
        int read = input.ReadAtLeast(command, command.Length, throwOnEndOfStream: false);
        if (read == 0) break;
        if (read != command.Length) throw new InvalidDataException("Incomplete tick command");
        int target = BinaryPrimitives.ReadUInt16LittleEndian(command);
        sbyte dx = unchecked((sbyte)command[2]), dy = unchecked((sbyte)command[3]);
        scene.Advance(target, dx, dy);
        if (native != null)
        {
            native.Advance(target, dx, dy);
            scene.Verify(native.State);
        }
        scene.WriteState(output, header[2] == 1);
    }
}
else throw new ArgumentException("Use stdin, native-check, math, generate BODY_COUNT TICKS FULL_STATE_FLAG, measure BODY_COUNT TICKS SAMPLES, workers-check BODY_COUNT or workers-measure BODY_COUNT TICKS SAMPLES.");
