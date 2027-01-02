# Library modules for formats, math, containers and jobs

These modules are imported as `library.NAME`. They have no global state and open
no files. Only `jobs` calls the operating system, through the host that a program
links. A function that allocates says so in its comment, and the caller frees the
result with the matching `dispose` or `close`.
The comment at the top of each file is the reference. This page helps to find it.

## Formats

A reader takes bytes in memory and returns a `FormatError` from
`library.format_error`. `try` passes on any value but `None`. After an error the
output is empty. Damaged input is refused and never read past its end.

| Module | What it does | Not supported |
| --- | --- | --- |
| `byte_stream` | what decoders use for data that is too large for memory: a source that they read, a sink that they write to, and the window between | |
| `inflate` | reads raw deflate data (RFC 1951), which `deflate` writes, whole or as a stream | |
| `gzip_decode`, `xz_decode`, `zstd_decode` | read `.gz`, `.xz` and `.zst` files as streams and check their checksums | filters in front of LZMA2, dictionaries |
| `tar_read`, `zip_read` | tell what is in a `.tar` that a decoder hands out, or in a `.zip` of any size, and give the contents of its files | sparse files, encryption |
| `nsis_read` | the same for the files that an NSIS installer for Windows would install, without running it | installers that are not one stream of LZMA |
| `tar_write` | writes a `.tar` with neither times nor owners, so that the same files give the same bytes on every computer | files of 8 GiB, paths over 255 bytes |
| `archive_keep` | which files of an archive are wanted, under which names, and whether a name is safe on every system | patterns other than `*.dll` |
| `unpack` | writes the files of an archive into a folder: `.tar`, also with gzip, xz or Zstandard, `.zip`, the packages of Alpine, conda and Debian, and what `nsis_read` reads | empty folders, owners, times |
| `zlib`, `adler32` | reads and writes zlib streams (RFC 1950), and their checksum | preset dictionaries |
| `deflate`, `gzip` | write raw deflate data and gzip members (RFC 1952): quickly with fixed codes, or in the fewest bytes they find with `deflate_best` and `gzip_best` | input in pieces |
| `huffman` | optimal code lengths within a limit, and the canonical codes of deflate for them | |
| `lzma_decode` | reads raw LZMA data, as `xz --format=raw` writes it, whole or as a stream, and the data of `lzma_encode` with its 5-byte header | the header of `.lzma` files |
| `lzma_encode` | writes LZMA in the fewest bytes it finds, for data that is made once and read often | speed, input in pieces |
| `lzx` | decodes the chunks of Microsoft LZX in order, windows of 2^15 to 2^21 bytes | the cabinet file around them |
| `png` | reads every color type, bit depth and interlacing as straight-alpha RGBA8, and writes 8-bit RGB or RGBA | color profiles, animation, more than 8 bits in the result |
| `image` | an 8-bit RGBA picture in memory | |
| `block_texture` | turns BC1, BC2 and BC3 blocks into an `image` | compressing, mipmaps |
| `ogg` | the packets of the first stream in an Ogg file in memory | chained streams |
| `vorbis` | Vorbis I to `f32` samples, whole or in pieces | seeking, floor type 0 of encoders before 1.0 |
| `xxhash` | XXH64, equal on every target, at once or in pieces | security: use `sha256` |
| `utf8` | counts, encodes and decodes code points, with U+FFFD for invalid bytes | |
| `color_text` | CSS color names and hex colors to RGBA bytes | color functions |
| `bit_reader` | reads fields from the lowest bit up | |
| `bit_writer` | writes fields and Exp-Golomb codes, highest bit first | |

The caller supplies the output buffer and its byte capacity. `position()`
counts all bits, even the unwritten ones when the buffer fills. `align_byte()`
pads with zeros and writes a partial final byte. Keep the total whole-byte
count within the range of `u32`. A writer with no room can measure the result.

```tower
import tower;
import library.bit_writer;

var output: u8[8] = default;
var writer: BitWriter = {out: &output[0], room: 8, ..default};
writer.put(5, 3);
writer.put_ue(1);
writer.put_se(-1);
var payload_bits = writer.position();
writer.align_byte();
```

`lzx` and functions with `_span` in their name write into storage of the caller. The
other decompressors replace the contents of a `ByteBuffer`. They take a limit, and
`png_decode` takes one in pixels, so a hostile file cannot use unlimited memory.
A packet of `ogg` is borrowed until the next call. The bytes given to
`vorbis_open` must stay until `vorbis_close`.

## Bytes and integers

- `big_endian` loads and stores 16-, 32- and 64-bit integers most significant byte
  first, at any address, as MP4, PNG and network protocols keep them. `unaligned`
  loads and stores 32- and 64-bit words at any address in the byte order of the
  target, as C does through `(uint32_t *)` casts.
- `swar` does byte arithmetic on eight bytes in a 64-bit word: sums of absolute
  differences and rounded averages, for targets without vector instructions.
- `c_integers` has what ported C code gets from casts, macros and builtins: the
  truncations of `(uint8_t)` and friends, `MAX`, `MIN`, `ABS`, and `__builtin_clz`,
  `ctz`, `popcount` and `bswap32` as single instructions, in every engine.
- `naturals` has whole numbers of any size, from zero up: arithmetic, quotients with their
  remainder, powers, the greatest common divisor, shifts, the operations on bits, and
  reading decimal digits.

## Fixed-point arithmetic

`library.fixed_point` works on integer accumulators. Choose the number of
fractional bits and round once, after adding the products. For example,
three samples weighted by a quarter, a half and a quarter have Q15 weights
8192, 16384 and 8192.

```tower
import tower;
import library.fixed_point;
import library.fixed_q32;

var sum: i32 = 8192 * 10 + 16384 * 20 + 8192 * 40;
var sample = fixed_round_shift(i32, sum, Q15FractionBits); // 22.5 rounds to 23
var half = fixed_q32_divide_integer(fixed_q32_from_int(1), 2);
var six = fixed_q32_multiply(fixed_q32_from_int(12), half);
```

`fixed_round_shift` rounds ties toward positive infinity without overflowing
at the limits of its type. Pass a shift from zero through one less than the
word width. For a bounded i32 sum you can include `fixed_round_bias_i32(bits)`
in the accumulator before shifting by the same number of bits.
`fixed_multiply_wrap_u32(x, y, Q16FractionBits)` keeps bits 16 through 47 of
the full unsigned product. It floors the scaled result and wraps on overflow.

`library.fixed_q32` represents a signed value as `FixedQ32 { raw: i64 }` in
units of 2⁻³². Add, subtract, negate, multiply and divide saturate.
Multiplication rounds ties toward positive infinity. It retains Intgine's
early saturation when the integer-word product falls outside [−2³², 2³²).
`fixed_q32_fast_multiply` instead drops the low word and wraps. Division
rounds ties away from zero and traps on a zero divisor. The dot and cross
products of two `FixedVec2` values saturate each product before combining them.

## Text

`byte_span` has `ByteSpan`, borrowed bytes with a length, and a NUL-terminated text
converts to one by itself. `span_ends_with`, `span_find`, `span_split` and their
neighbors take either and allocate nothing.
`text_builder` appends text and numbers to a `ByteBuffer`. After the first failed
allocation it writes nothing more, so one `ok()` at the end is enough:

```tower
import tower;
import library.byte_span;
import library.text_builder;

var line: TextBuilder = default;
defer line.dispose();
var sizes = span_split("64x48,1920x1080", ",");
foreach (var &size in &sizes) {
    if span_ends_with(size, "1080") { line.format("{} is {} characters, ").text(size).value(size.length); }
}
line.format("{}% of 0x{}").fixed(12.5, 1).hex(255, 4);
if line.ok() { use(line.c_text()); }    // 1920x1080 is 9 characters, 12.5% of 0x00ff
```

Each `{}` is filled by the next call that writes something, and a `{}` left over
makes `ok()` false. An empty needle is found at the position where the search
starts, an empty separator splits nothing, and `bytes_replace_all` with an empty
text to replace changes nothing. `==` compares a `u8*` with a string literal, and
`text_equal` two texts that are not literals.

## Numbers and bytes as text

- `fixed_decimal` writes an `f64` with a fixed number of digits after the point: the
  exact binary value rounded half to even, as C's `printf("%.Nf")` writes it with musl.
- `number_scan` reads the number at the start of a text as C's `strtoul` and `strtod`
  read it with musl: white space, then the longest prefix that is a number, decimal or
  hexadecimal, correctly rounded. Text without one gives 0.
- `base85` writes 5 characters for every 4 bytes (base64 needs 5.33), from an alphabet
  without `"`, `$`, `%`, `&`, `'`, `<`, `>`, `\` and the backquote, so that binary data
  can stand in JavaScript and HTML source without escapes.

## JSON

`json` reads strict RFC 8259 text into one array of nodes, and errors have a line
and a column. `json_writer` appends a document to a `ByteBuffer`. Numbers keep
every bit: `float_decimal` finds the shortest text that reads back to the same
value.

`json_map` reads a struct and writes it back. One function names the members and
serves both directions:

```tower
struct Lamp { power: f32; name: u8*; }
fn lamp_members(map: JsonMap*, lamp: Lamp*): void {
    json_field(map, "Power", &lamp.power);
    json_field(map, "Name", &lamp.name);
}
```

A member that is missing or null keeps the value the struct had. A failed load
changes nothing. Texts belong to the `JsonMemory` that the caller passes.

`json_syntax` is a grammar for JSON in Tower source, so that a mistake is a syntax
error at its own place: `var text: syntax(JsonTree) = {"Power": 60};`.

## Math and geometry

- `trigonometry` has sine and cosine in `f64` without a C library, for angles up to
  2^30 radians. A larger angle gives NaN. `exponential` has powers of two within one
  part in a million, and `easing` has sine curves for animation.
  `trigonometry` also has `sine_turns`, the sine of an angle in full turns with the
  arithmetic of the h264-mp4-encoder's C code, and `Pi`.
- `float_math` has square root, floor, magnitude and conversions of `f32`, and every
  rounding, square root and saturating conversion of WebAssembly in `f32` and `f64`
  under the names of its instructions (`f64_nearest`, `u32_trunc_sat_f64`). Compiled and
  in bytecode, each is one instruction; `--interpret` runs Tower bodies with the same results.
  Shaders have those for `f32` that give 32 bits. On a graphics card, `f32_sqrt` can be
  off by a few units in the last place.
- `exp2f`, `log2f`, `atan2f` (with `atanf`) and `fmod` are ports of musl's functions
  that return the same bits for every input, for code that must agree with C. Their
  notices are in the files.
- `fft` is a complex Fourier transform for sizes with no prime factors but 2, 3 and 5,
  in `f32` with real and imaginary parts apart, four neighbors at a time with
  `simd128`. The forward MDCTs of AAC and Opus are built on it.
- `mdct` is the inverse transform of Vorbis for sizes from 64 to 65536. Threads may
  share a plan, each with its own scratch storage.
- `random` has two generators whose state the caller owns. They are not for
  cryptography.
- `overlap_shapes` tells whether boxes and circles overlap. `overlap_world` tracks
  many of them as they move, and reports when a pair begins and ends. `grid_line`
  visits the cells between two cells.
- `value_noise` has smooth noise in one and two dimensions from a seed. CPU targets agree
  on every bit.
- `graphics.texture_atlas` packs rectangles into pages. It does not touch a graphics
  device.
- `graphics.bitmap_font` measures and lays out UTF-8 text with glyphs that are
  rectangles in texture pages. It draws nothing and reads no font file.

## 3D scenes

Coordinates are right-handed with +Y up, a camera looks along -Z, and angles are in
radians. What acts on a value is its method, and what makes one is a function that begins
with the name of its type:

```tower
var rotation = quaternion_look(target - place, {0.0, 1.0, 0.0}) * quaternion_about({0.0, 0.0, 1.0}, roll);
var ray: Ray = {origin: place, direction: rotation.turn({0.0, 0.0, -1.0})};
if ray.hits_box(box3_around(center, half), &distance) { light = saturate(normal.dot(toward_sun)); }
```

| Module | What it does | In shaders |
| --- | --- | --- |
| `vector_math` | products, lengths and directions as methods of `f32_2`, `f32_3` and `f32_4`, blends and limits | yes |
| `graphics.matrix4` | matrices for column vectors, inverses, and projections with normal, reversed or infinite depth | all but `matrix4_rotation_z`, `at` and `inverse` |
| `bounds`, `ray` | planes, boxes and spheres, and where a ray meets them | yes, in module shaders without `box3_of_points` |
| `graphics.frustum` | what a view can see. It can say yes to something just outside, never no to something visible | yes |
| `angle` | the angle of a direction, and an angle brought into one turn, in `f64` without a C library | no |
| `quaternion` | rotations, their products and blends | all but `quaternion_about` and `slerp` |
| `transform` | place, rotation and scale of an object in the space of its parent | yes, in module shaders without `transform_worlds` |
| `graphics.camera` | a perspective or orthographic lens, its matrices, and the ray through a place of the picture | yes |
| `graphics.camera_controls` | flying, walking and orbiting as pure functions of a pose and the input of a frame | no |
| `graphics.mesh_shapes` | plane, box, sphere, cylinder, cone and torus as triangles in memory of the caller | no |

`graphics.color` converts between linear values and sRGB. Lengths need a square root,
so `tower --test` without a native runtime cannot run most of these tests.

## Containers and jobs

- `slice` is a borrowed view, `text_map` a hash map from text to `u32`, and
  `stable_sort` a merge sort for any type with `<`.
- `jobs` is a parallel loop on the threads of a `work_pool`, and `job_lists`
  collects its results in an order that does not depend on the number of workers.
  A program links one host: `host.jobs_linux`, `host.jobs_windows`, `host.jobs_macos`,
  or `host.jobs_portable`, which has no threads.
- `atomics` declares the atomic operations that the compiler lowers. A target
  without them links `host.atomics_portable`.

## Tests

The [library suites](../scaffolding/tests/library_suites) compile shared code
once per program. The formats suite tests compression, checksums and archive
readers. The media suite tests images and audio. The other suites cover
values, jobs, JSON, scenes and platform services. You can also test one module.

```sh
tower --test scaffolding/library/png_test.tower
```
