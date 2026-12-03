using System.Buffers.Binary;

const int BodyCount = 17;
const int InputCapacity = 64;
const int MaxSpeed = 256;
const int ImpulseScale = 16;

using var input = Console.OpenStandardInput();
using var output = Console.OpenStandardOutput();
var commands = new byte[InputCapacity];
int length = input.ReadAtLeast(commands, commands.Length, throwOnEndOfStream: false);
var positions = new int[BodyCount];
int velocity = 0;
Span<byte> state = stackalloc byte[8];

foreach (byte command in commands.AsSpan(0, length))
{
    velocity = Math.Clamp(velocity + unchecked((sbyte)command) * ImpulseScale, -MaxSpeed, MaxSpeed);
    for (int body = 0; body < BodyCount; body++)
    {
        int speed = body == 0 ? velocity : body - 9;
        positions[body] += speed;
        BinaryPrimitives.WriteInt32LittleEndian(state, positions[body]);
        BinaryPrimitives.WriteInt32LittleEndian(state[4..], speed);
        output.Write(state);
    }
}
