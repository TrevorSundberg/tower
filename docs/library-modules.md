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
| `inflate` | reads raw deflate data (RFC 1951), which `deflate` writes | input in pieces |
| `zlib`, `adler32` | reads and writes zlib streams (RFC 1950), and their checksum | preset dictionaries |
| `lzx` | decodes the chunks of Microsoft LZX in order, windows of 2^15 to 2^21 bytes | the cabinet file around them |
| `png` | reads every color type, bit depth and interlacing as straight-alpha RGBA8, and writes 8-bit RGB or RGBA | color profiles, animation, more than 8 bits in the result |
| `image` | an 8-bit RGBA picture in memory | |
| `block_texture` | turns BC1, BC2 and BC3 blocks into an `image` | compressing, mipmaps |
| `ogg` | the packets of the first stream in an Ogg file in memory | chained streams |
| `vorbis` | Vorbis I to `f32` samples, whole or in pieces | seeking, floor type 0 of encoders before 1.0 |
| `xxhash` | XXH64, equal on every target | security: use `sha256` |
| `utf8` | counts, encodes and decodes code points, with U+FFFD for invalid bytes | |
| `color_text` | CSS color names and hex colors to RGBA bytes | color functions |
| `bit_reader` | reads fields from the lowest bit up | |

`lzx` and functions with `_span` in their name write into storage of the caller. The
other decompressors replace the contents of a `ByteBuffer`. They take a limit, and
`png_decode` takes one in pixels, so a hostile file cannot use unlimited memory.
A packet of `ogg` is borrowed until the next call. The bytes given to
`vorbis_open` must stay until `vorbis_close`.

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
- `float_math` has square root, floor, magnitude and conversions of `f32`. They need
  native code, so `towerc --test` without a native runtime cannot call them.
- `mdct` is the inverse transform of Vorbis for sizes from 64 to 65536. Threads may
  share a plan, each with its own scratch storage.
- `random` has two generators whose state the caller owns. They are not for
  cryptography.
- `overlap_shapes` tells whether boxes and circles overlap. `overlap_world` tracks
  many of them as they move, and reports when a pair begins and ends. `grid_line`
  visits the cells between two cells.
- `graphics.texture_atlas` packs rectangles into pages. It does not touch a graphics
  device.

## Containers and jobs

- `slice` is a borrowed view, `text_map` a hash map from text to `u32`, and
  `stable_sort` a merge sort for any type with `<`.
- `jobs` is a parallel loop on the threads of a `work_pool`, and `job_lists`
  collects its results in an order that does not depend on the number of workers.
  A program links one host: `host.jobs_linux`, `host.jobs_windows`, or
  `host.jobs_portable`, which has no threads.
- `atomics` declares the atomic operations that the compiler lowers. A target
  without them links `host.atomics_portable`.

## Tests

The tests of these modules run in four programs, `formats_suite`, `values_suite`,
`jobs_suite` and `json_suite` in `scaffolding/tests/library_suites`, so that the code
they share compiles once. A single module can still be tested alone:

```sh
towerc --test scaffolding/library/png_test.tower
```
