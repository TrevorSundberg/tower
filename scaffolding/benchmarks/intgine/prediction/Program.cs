using System.Buffers.Binary;
using System.Diagnostics;

const int BodyCount = 17;
const int InputCapacity = 64;

if (args.Length != 0)
{
    if (args.Length != 3 || args[0] != "--measure")
        throw new ArgumentException("Expected --measure INPUT EXPECTED");
    var fixture = File.ReadAllBytes(args[1]);
    var oracle = File.ReadAllBytes(args[2]);
    int outputSize = fixture.Length * BodyCount * 8;
    if (fixture.Length > InputCapacity || oracle.Length != outputSize)
        throw new InvalidDataException("Invalid prediction fixture");
    const int repetitions = 128;
    var batch = new byte[outputSize * repetitions];
    using var process = Process.GetCurrentProcess();
    Console.WriteLine("sample,repetitions,clock_ticks,clock_hz,working_bytes,allocated_bytes");
    for (int sample = -2; sample < 7; sample++)
    {
        long allocated = GC.GetAllocatedBytesForCurrentThread();
        long start = Stopwatch.GetTimestamp();
        for (int repeat = 0; repeat < repetitions; repeat++)
            Simulate(fixture, batch.AsSpan(repeat * outputSize, outputSize));
        long elapsed = Stopwatch.GetTimestamp() - start;
        allocated = GC.GetAllocatedBytesForCurrentThread() - allocated;
        for (int repeat = 0; repeat < repetitions; repeat++)
            if (!batch.AsSpan(repeat * outputSize, outputSize).SequenceEqual(oracle))
                throw new InvalidDataException($"Prediction differs in sample {sample}, repetition {repeat}");
        if (sample >= 0)
        {
            process.Refresh();
            Console.WriteLine($"{sample},{repetitions},{elapsed},{Stopwatch.Frequency},{process.WorkingSet64},{allocated}");
        }
    }
    return;
}

using var input = Console.OpenStandardInput();
using var output = Console.OpenStandardOutput();
Span<byte> commands = stackalloc byte[InputCapacity];
int length = input.ReadAtLeast(commands, commands.Length, throwOnEndOfStream: false);
Span<byte> states = stackalloc byte[length * BodyCount * 8];
Simulate(commands[..length], states);
output.Write(states);

static void Simulate(ReadOnlySpan<byte> commands, Span<byte> output)
{
    const int BodyCount = 17;
    const int MaxSpeed = 256;
    const int ImpulseScale = 16;
    Span<int> positions = stackalloc int[BodyCount];
    positions.Clear();
    int velocity = 0;
    int offset = 0;
    foreach (byte command in commands)
    {
        velocity = Math.Clamp(velocity + unchecked((sbyte)command) * ImpulseScale, -MaxSpeed, MaxSpeed);
        for (int body = 0; body < BodyCount; body++)
        {
            int speed = body == 0 ? velocity : body - 9;
            positions[body] += speed;
            BinaryPrimitives.WriteInt32LittleEndian(output[offset..], positions[body]);
            BinaryPrimitives.WriteInt32LittleEndian(output[(offset + 4)..], speed);
            offset += 8;
        }
    }
}
