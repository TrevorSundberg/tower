// Independent oracle for library.simd128: clang's wasm_simd128.h executed by a
// real WebAssembly engine. Prints one FNV-1a digest per operation over a fixed
// set of edge-case vectors. NaN lanes of float arithmetic results are replaced
// by the canonical quiet NaN because wasm allows any NaN there.
// Build: clang --target=wasm32-wasip1 -msimd128 -O1 simd128_oracle.c -o oracle.wasm
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <wasm_simd128.h>

#define VECTORS 23
static uint8_t inputs[VECTORS][16];
static uint64_t hash;
static uint64_t total = 1469598103934665603ull;

static void begin(void) { hash = 1469598103934665603ull; }
static void mix(const void *data, int length) {
  const uint8_t *p = data;
  for (int i = 0; i < length; i++) { hash ^= p[i]; hash *= 1099511628211ull; }
}
static void end(const char *name) {
  printf("%s %llu\n", name, (unsigned long long)hash);
  total ^= hash; total *= 1099511628211ull;
}
static v128_t in(int i) { return wasm_v128_load(inputs[i]); }
static void mix_v(v128_t v) { uint8_t b[16]; wasm_v128_store(b, v); mix(b, 16); }
// Canonicalize NaN lanes: kind 4 = f32 lanes, 8 = f64 lanes.
static void mix_f(v128_t v, int kind) {
  uint8_t b[16]; wasm_v128_store(b, v);
  if (kind == 4) for (int i = 0; i < 16; i += 4) { uint32_t w; memcpy(&w, b + i, 4); if ((w & 0x7fffffffu) > 0x7f800000u) { w = 0x7fc00000u; memcpy(b + i, &w, 4); } }
  if (kind == 8) for (int i = 0; i < 16; i += 8) { uint64_t w; memcpy(&w, b + i, 8); if ((w & 0x7fffffffffffffffull) > 0x7ff0000000000000ull) { w = 0x7ff8000000000000ull; memcpy(b + i, &w, 8); } }
  mix(b, 16);
}

static uint32_t seed = 12345;
static uint8_t next_byte(void) { seed = seed * 1103515245u + 12345u; return (uint8_t)(seed >> 16); }

static void setup(void) {
  memset(inputs, 0, sizeof inputs);
  memset(inputs[1], 0xff, 16);
  memset(inputs[2], 0x80, 16);
  memset(inputs[3], 0x7f, 16);
  for (int i = 0; i < 16; i++) { inputs[4][i] = i; inputs[5][i] = 240 + i; inputs[11][i] = (i & 1) ? 0xff : 0; }
  int16_t h[8] = {0, 1, -1, 32767, -32768, 255, -256, 0x7f80}; memcpy(inputs[6], h, 16);
  int32_t w[4] = {0, -1, INT32_MIN, INT32_MAX}; memcpy(inputs[7], w, 16);
  int64_t d[2] = {INT64_MIN, INT64_MAX}; memcpy(inputs[8], d, 16);
  for (int i = 0; i < 16; i++) inputs[9][i] = next_byte();
  seed = 777; for (int i = 0; i < 16; i++) inputs[10][i] = next_byte();
  uint32_t f[5][4] = {
    {0x00000000u, 0x80000000u, 0x3f800000u, 0xbf800000u},   // 0, -0, 1, -1
    {0x3f000000u, 0x3fc00000u, 0x40200000u, 0xc0200000u},   // 0.5, 1.5, 2.5, -2.5
    {0x7f800000u, 0xff800000u, 0x7fc00000u, 0xffc00123u},   // inf, -inf, NaN, -NaN payload
    {0x00000001u, 0x7f7fffffu, 0x4f000000u, 0xcf000001u},   // min subnormal, max, 2^31, -(2^31+256)
    {0x4f800000u, 0xd0153f2du, 0x4b800001u, 0x3effffffu}};  // 2^32, -1e10, 16777218, 0.49999997
  for (int k = 0; k < 5; k++) memcpy(inputs[12 + k], f[k], 16);
  uint64_t g[6][2] = {
    {0x0000000000000000ull, 0x8000000000000000ull},         // 0, -0
    {0x3ff8000000000000ull, 0xc004000000000000ull},         // 1.5, -2.5
    {0x7ff0000000000000ull, 0x7ff8000000000000ull},         // inf, NaN
    {0x0000000000000001ull, 0x7fefffffffffffffull},         // min subnormal, max
    {0x41dfffffffe00000ull, 0xc1e00000001ccccdull},         // 2147483647.5, -2147483648.9
    {0x41efffffffffcccdull, 0xbfeccccccccccccdull}};        // 4294967295.9, -0.9
  for (int k = 0; k < 6; k++) memcpy(inputs[17 + k], g[k], 16);
}

typedef v128_t (*binary)(v128_t, v128_t);
typedef v128_t (*unary)(v128_t);
typedef v128_t (*shift)(v128_t, uint32_t);
#define B(name, kind) { #name, wrap_##name, kind },
#define DEFINE_B(name) static v128_t wrap_##name(v128_t a, v128_t b) { return wasm_##name(a, b); }
#define DEFINE_U(name) static v128_t wrap_##name(v128_t a) { return wasm_##name(a); }
#define DEFINE_S(name) static v128_t wrap_##name(v128_t a, uint32_t n) { return wasm_##name(a, n); }

#define BINARY_LIST(X) \
  X(v128_and,0) X(v128_or,0) X(v128_xor,0) X(v128_andnot,0) \
  X(i8x16_eq,0) X(i8x16_ne,0) X(i8x16_lt,0) X(u8x16_lt,0) X(i8x16_gt,0) X(u8x16_gt,0) X(i8x16_le,0) X(u8x16_le,0) X(i8x16_ge,0) X(u8x16_ge,0) \
  X(i16x8_eq,0) X(i16x8_ne,0) X(i16x8_lt,0) X(u16x8_lt,0) X(i16x8_gt,0) X(u16x8_gt,0) X(i16x8_le,0) X(u16x8_le,0) X(i16x8_ge,0) X(u16x8_ge,0) \
  X(i32x4_eq,0) X(i32x4_ne,0) X(i32x4_lt,0) X(u32x4_lt,0) X(i32x4_gt,0) X(u32x4_gt,0) X(i32x4_le,0) X(u32x4_le,0) X(i32x4_ge,0) X(u32x4_ge,0) \
  X(i64x2_eq,0) X(i64x2_ne,0) X(i64x2_lt,0) X(i64x2_gt,0) X(i64x2_le,0) X(i64x2_ge,0) \
  X(f32x4_eq,0) X(f32x4_ne,0) X(f32x4_lt,0) X(f32x4_gt,0) X(f32x4_le,0) X(f32x4_ge,0) \
  X(f64x2_eq,0) X(f64x2_ne,0) X(f64x2_lt,0) X(f64x2_gt,0) X(f64x2_le,0) X(f64x2_ge,0) \
  X(i8x16_add,0) X(i8x16_add_sat,0) X(u8x16_add_sat,0) X(i8x16_sub,0) X(i8x16_sub_sat,0) X(u8x16_sub_sat,0) \
  X(i8x16_min,0) X(u8x16_min,0) X(i8x16_max,0) X(u8x16_max,0) X(u8x16_avgr,0) \
  X(i16x8_add,0) X(i16x8_add_sat,0) X(u16x8_add_sat,0) X(i16x8_sub,0) X(i16x8_sub_sat,0) X(u16x8_sub_sat,0) X(i16x8_mul,0) \
  X(i16x8_min,0) X(u16x8_min,0) X(i16x8_max,0) X(u16x8_max,0) X(u16x8_avgr,0) X(i16x8_q15mulr_sat,0) \
  X(i32x4_add,0) X(i32x4_sub,0) X(i32x4_mul,0) X(i32x4_min,0) X(u32x4_min,0) X(i32x4_max,0) X(u32x4_max,0) X(i32x4_dot_i16x8,0) \
  X(i64x2_add,0) X(i64x2_sub,0) X(i64x2_mul,0) \
  X(f32x4_add,4) X(f32x4_sub,4) X(f32x4_mul,4) X(f32x4_div,4) X(f32x4_min,4) X(f32x4_max,4) X(f32x4_pmin,0) X(f32x4_pmax,0) \
  X(f64x2_add,8) X(f64x2_sub,8) X(f64x2_mul,8) X(f64x2_div,8) X(f64x2_min,8) X(f64x2_max,8) X(f64x2_pmin,0) X(f64x2_pmax,0) \
  X(i8x16_narrow_i16x8,0) X(u8x16_narrow_i16x8,0) X(i16x8_narrow_i32x4,0) X(u16x8_narrow_i32x4,0) \
  X(i16x8_extmul_low_i8x16,0) X(i16x8_extmul_high_i8x16,0) X(u16x8_extmul_low_u8x16,0) X(u16x8_extmul_high_u8x16,0) \
  X(i32x4_extmul_low_i16x8,0) X(i32x4_extmul_high_i16x8,0) X(u32x4_extmul_low_u16x8,0) X(u32x4_extmul_high_u16x8,0) \
  X(i64x2_extmul_low_i32x4,0) X(i64x2_extmul_high_i32x4,0) X(u64x2_extmul_low_u32x4,0) X(u64x2_extmul_high_u32x4,0) \
  X(i8x16_swizzle,0)

#define UNARY_LIST(X) \
  X(v128_not,0) X(i8x16_abs,0) X(i8x16_neg,0) X(i8x16_popcnt,0) X(i16x8_abs,0) X(i16x8_neg,0) X(i32x4_abs,0) X(i32x4_neg,0) X(i64x2_abs,0) X(i64x2_neg,0) \
  X(f32x4_abs,0) X(f32x4_neg,0) X(f32x4_sqrt,4) X(f32x4_ceil,4) X(f32x4_floor,4) X(f32x4_trunc,4) X(f32x4_nearest,4) \
  X(f64x2_abs,0) X(f64x2_neg,0) X(f64x2_sqrt,8) X(f64x2_ceil,8) X(f64x2_floor,8) X(f64x2_trunc,8) X(f64x2_nearest,8) \
  X(i32x4_trunc_sat_f32x4,0) X(u32x4_trunc_sat_f32x4,0) X(f32x4_convert_i32x4,0) X(f32x4_convert_u32x4,0) \
  X(f64x2_convert_low_i32x4,0) X(f64x2_convert_low_u32x4,0) X(i32x4_trunc_sat_f64x2_zero,0) X(u32x4_trunc_sat_f64x2_zero,0) \
  X(f32x4_demote_f64x2_zero,4) X(f64x2_promote_low_f32x4,8) \
  X(i16x8_extend_low_i8x16,0) X(i16x8_extend_high_i8x16,0) X(u16x8_extend_low_u8x16,0) X(u16x8_extend_high_u8x16,0) \
  X(i32x4_extend_low_i16x8,0) X(i32x4_extend_high_i16x8,0) X(u32x4_extend_low_u16x8,0) X(u32x4_extend_high_u16x8,0) \
  X(i64x2_extend_low_i32x4,0) X(i64x2_extend_high_i32x4,0) X(u64x2_extend_low_u32x4,0) X(u64x2_extend_high_u32x4,0) \
  X(i16x8_extadd_pairwise_i8x16,0) X(u16x8_extadd_pairwise_u8x16,0) X(i32x4_extadd_pairwise_i16x8,0) X(u32x4_extadd_pairwise_u16x8,0)

#define SHIFT_LIST(X) \
  X(i8x16_shl) X(i8x16_shr) X(u8x16_shr) X(i16x8_shl) X(i16x8_shr) X(u16x8_shr) \
  X(i32x4_shl) X(i32x4_shr) X(u32x4_shr) X(i64x2_shl) X(i64x2_shr) X(u64x2_shr)

#define DB(name, kind) DEFINE_B(name)
#define DU(name, kind) DEFINE_U(name)
BINARY_LIST(DB)
UNARY_LIST(DU)
SHIFT_LIST(DEFINE_S)

static const struct { const char *name; binary f; int kind; } binaries[] = { BINARY_LIST(B) };
static const struct { const char *name; unary f; int kind; } unaries[] = { UNARY_LIST(B) };
#define S(name) { #name, wrap_##name },
static const struct { const char *name; shift f; } shifts[] = { SHIFT_LIST(S) };

static const uint32_t counts[] = {0, 1, 3, 7, 8, 9, 15, 16, 17, 31, 32, 33, 63, 64, 65, 255, 1000};

static void bitselect_and_reductions(void) {
  begin(); for (int i = 0; i < VECTORS; i++) for (int j = 0; j < VECTORS; j++) for (int k = 0; k < VECTORS; k += 5) mix_v(wasm_v128_bitselect(in(i), in(j), in(k))); end("v128_bitselect");
  begin(); for (int i = 0; i < VECTORS; i++) { uint8_t t = wasm_v128_any_true(in(i)); mix(&t, 1); } end("v128_any_true");
  begin(); for (int i = 0; i < VECTORS; i++) { uint8_t t[4] = {wasm_i8x16_all_true(in(i)), wasm_i16x8_all_true(in(i)), wasm_i32x4_all_true(in(i)), wasm_i64x2_all_true(in(i))}; mix(t, 4); } end("all_true");
  begin(); for (int i = 0; i < VECTORS; i++) { uint32_t t[4] = {wasm_i8x16_bitmask(in(i)), wasm_i16x8_bitmask(in(i)), wasm_i32x4_bitmask(in(i)), wasm_i64x2_bitmask(in(i))}; mix(t, 16); } end("bitmask");
}

#define LANES16(M) M(0) M(1) M(2) M(3) M(4) M(5) M(6) M(7) M(8) M(9) M(10) M(11) M(12) M(13) M(14) M(15)
#define LANES8(M) M(0) M(1) M(2) M(3) M(4) M(5) M(6) M(7)
#define LANES4(M) M(0) M(1) M(2) M(3)
#define LANES2(M) M(0) M(1)

static void lanes(void) {
  begin();
  for (int i = 0; i < VECTORS; i++) {
    v128_t v = in(i);
#define E8(k) { int8_t a = wasm_i8x16_extract_lane(v, k); uint8_t b = wasm_u8x16_extract_lane(v, k); mix(&a, 1); mix(&b, 1); }
#define E16(k) { int16_t a = wasm_i16x8_extract_lane(v, k); uint16_t b = wasm_u16x8_extract_lane(v, k); mix(&a, 2); mix(&b, 2); }
#define E32(k) { int32_t a = wasm_i32x4_extract_lane(v, k); uint32_t b = wasm_u32x4_extract_lane(v, k); float c = wasm_f32x4_extract_lane(v, k); mix(&a, 4); mix(&b, 4); mix(&c, 4); }
#define E64(k) { int64_t a = wasm_i64x2_extract_lane(v, k); uint64_t b = wasm_u64x2_extract_lane(v, k); double c = wasm_f64x2_extract_lane(v, k); mix(&a, 8); mix(&b, 8); mix(&c, 8); }
    LANES16(E8) LANES8(E16) LANES4(E32) LANES2(E64)
  }
  end("extract_lane");
  begin();
  for (int i = 0; i < VECTORS; i++) {
    v128_t v = in(i); v128_t w = in((i + 7) % VECTORS);
#define R8(k) mix_v(wasm_i8x16_replace_lane(v, k, wasm_i8x16_extract_lane(w, (k + 3) & 15))); mix_v(wasm_u8x16_replace_lane(v, k, wasm_u8x16_extract_lane(w, k)));
#define R16(k) mix_v(wasm_i16x8_replace_lane(v, k, wasm_i16x8_extract_lane(w, (k + 3) & 7))); mix_v(wasm_u16x8_replace_lane(v, k, wasm_u16x8_extract_lane(w, k)));
#define R32(k) mix_v(wasm_i32x4_replace_lane(v, k, wasm_i32x4_extract_lane(w, (k + 1) & 3))); mix_v(wasm_u32x4_replace_lane(v, k, wasm_u32x4_extract_lane(w, k))); mix_v(wasm_f32x4_replace_lane(v, k, wasm_f32x4_extract_lane(w, (k + 2) & 3)));
#define R64(k) mix_v(wasm_i64x2_replace_lane(v, k, wasm_i64x2_extract_lane(w, 1 - k))); mix_v(wasm_u64x2_replace_lane(v, k, wasm_u64x2_extract_lane(w, k))); mix_v(wasm_f64x2_replace_lane(v, k, wasm_f64x2_extract_lane(w, 1 - k)));
    LANES16(R8) LANES8(R16) LANES4(R32) LANES2(R64)
  }
  end("replace_lane");
  begin();
  for (int i = 0; i < VECTORS; i++) {
    v128_t v = in(i);
    mix_v(wasm_i8x16_splat(wasm_i8x16_extract_lane(v, 3))); mix_v(wasm_u8x16_splat(wasm_u8x16_extract_lane(v, 9)));
    mix_v(wasm_i16x8_splat(wasm_i16x8_extract_lane(v, 2))); mix_v(wasm_u16x8_splat(wasm_u16x8_extract_lane(v, 5)));
    mix_v(wasm_i32x4_splat(wasm_i32x4_extract_lane(v, 1))); mix_v(wasm_u32x4_splat(wasm_u32x4_extract_lane(v, 3)));
    mix_v(wasm_i64x2_splat(wasm_i64x2_extract_lane(v, 0))); mix_v(wasm_u64x2_splat(wasm_u64x2_extract_lane(v, 1)));
    mix_v(wasm_f32x4_splat(wasm_f32x4_extract_lane(v, 2))); mix_v(wasm_f64x2_splat(wasm_f64x2_extract_lane(v, 1)));
    mix_v(wasm_i8x16_make(wasm_i8x16_extract_lane(v, 15), 1, -2, 3, -4, 5, -6, 7, -8, 9, -10, 11, -12, 13, -128, 127));
    mix_v(wasm_u8x16_make(wasm_u8x16_extract_lane(v, 0), 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 200, 255));
    mix_v(wasm_i16x8_make(wasm_i16x8_extract_lane(v, 7), 1, -2, 3, -32768, 5, 32767, 7));
    mix_v(wasm_u16x8_make(wasm_u16x8_extract_lane(v, 1), 1, 2, 3, 65535, 5, 6, 40000));
    mix_v(wasm_i32x4_make(wasm_i32x4_extract_lane(v, 2), -1, INT32_MIN, 7));
    mix_v(wasm_u32x4_make(wasm_u32x4_extract_lane(v, 0), 1, 4000000000u, 7));
    mix_v(wasm_i64x2_make(wasm_i64x2_extract_lane(v, 1), -5));
    mix_v(wasm_u64x2_make(wasm_u64x2_extract_lane(v, 0), 5));
    mix_v(wasm_f32x4_make(wasm_f32x4_extract_lane(v, 1), 1.5f, -0.0f, wasm_f32x4_extract_lane(v, 3)));
    mix_v(wasm_f64x2_make(wasm_f64x2_extract_lane(v, 0), -2.25));
  }
  end("make_splat");
}

static void shuffles(void) {
  begin();
  for (int i = 0; i < VECTORS; i++) {
    v128_t a = in(i), b = in((i + 5) % VECTORS), z = wasm_i64x2_const_splat(0);
    mix_v(wasm_i8x16_shuffle(a, b, 0, 16, 1, 17, 2, 18, 3, 19, 4, 20, 5, 21, 6, 22, 7, 23));
    mix_v(wasm_i8x16_shuffle(a, b, 8, 24, 9, 25, 10, 26, 11, 27, 12, 28, 13, 29, 14, 30, 15, 31));
    mix_v(wasm_i8x16_shuffle(a, z, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16));
    mix_v(wasm_i8x16_shuffle(a, z, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19));
    mix_v(wasm_i8x16_shuffle(a, z, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23));
    mix_v(wasm_i8x16_shuffle(a, b, 15, 14, 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0));
    mix_v(wasm_i8x16_shuffle(a, b, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 5));
    mix_v(wasm_i8x16_shuffle(a, b, 31, 0, 30, 1, 29, 2, 28, 3, 27, 4, 26, 5, 25, 6, 24, 7));
    mix_v(wasm_i16x8_shuffle(a, b, 0, 8, 1, 9, 2, 10, 3, 11));
    mix_v(wasm_i16x8_shuffle(a, b, 4, 12, 5, 13, 6, 14, 7, 15));
    mix_v(wasm_i16x8_shuffle(a, b, 1, 3, 5, 7, 9, 11, 13, 15));
    mix_v(wasm_i16x8_shuffle(a, b, 7, 6, 5, 4, 3, 2, 1, 0));
    mix_v(wasm_i32x4_shuffle(a, b, 0, 4, 1, 5));
    mix_v(wasm_i32x4_shuffle(a, b, 2, 6, 3, 7));
    mix_v(wasm_i32x4_shuffle(a, b, 3, 2, 1, 0));
    mix_v(wasm_i32x4_shuffle(a, b, 1, 1, 1, 1));
    mix_v(wasm_i64x2_shuffle(a, b, 0, 2));
    mix_v(wasm_i64x2_shuffle(a, b, 1, 3));
    mix_v(wasm_i64x2_shuffle(a, b, 1, 0));
    mix_v(wasm_i64x2_shuffle(a, b, 3, 2));
  }
  end("shuffle");
}

static uint8_t memory[64];
static void memory_ops(void) {
  seed = 4242; for (int i = 0; i < 64; i++) memory[i] = next_byte();
  begin();
  for (int o = 0; o < 48; o++) {
    const uint8_t *p = memory + o;
    mix_v(wasm_v128_load(p));
    mix_v(wasm_v128_load8_splat(p)); mix_v(wasm_v128_load16_splat(p)); mix_v(wasm_v128_load32_splat(p)); mix_v(wasm_v128_load64_splat(p));
    mix_v(wasm_i16x8_load8x8(p)); mix_v(wasm_u16x8_load8x8(p)); mix_v(wasm_i32x4_load16x4(p)); mix_v(wasm_u32x4_load16x4(p));
    mix_v(wasm_i64x2_load32x2(p)); mix_v(wasm_u64x2_load32x2(p));
    mix_v(wasm_v128_load32_zero(p)); mix_v(wasm_v128_load64_zero(p));
    v128_t v = in(o % VECTORS);
    mix_v(wasm_v128_load8_lane(p, v, 0)); mix_v(wasm_v128_load8_lane(p, v, 15)); mix_v(wasm_v128_load8_lane(p, v, 7));
    mix_v(wasm_v128_load16_lane(p, v, 0)); mix_v(wasm_v128_load16_lane(p, v, 7)); mix_v(wasm_v128_load16_lane(p, v, 3));
    mix_v(wasm_v128_load32_lane(p, v, 0)); mix_v(wasm_v128_load32_lane(p, v, 3)); mix_v(wasm_v128_load32_lane(p, v, 2));
    mix_v(wasm_v128_load64_lane(p, v, 0)); mix_v(wasm_v128_load64_lane(p, v, 1));
  }
  end("loads");
  begin();
  for (int o = 0; o < 48; o++) {
    uint8_t out[64]; memset(out, 0, 64);
    v128_t v = in(o % VECTORS);
    wasm_v128_store(out + o, v); mix(out, 64);
    memset(out, 0, 64); wasm_v128_store8_lane(out + o, v, 11); wasm_v128_store16_lane(out + o + 1, v, 5); wasm_v128_store32_lane(out + o + 3, v, 2); wasm_v128_store64_lane(out + o + 7, v, 1); mix(out, 64);
    memset(out, 0, 64); wasm_v128_store8_lane(out + o, v, 0); wasm_v128_store16_lane(out + o + 2, v, 0); wasm_v128_store32_lane(out + o + 5, v, 0); wasm_v128_store64_lane(out + o + 9, v, 0); mix(out, 64);
  }
  end("stores");
}

int main(void) {
  setup();
  for (unsigned k = 0; k < sizeof binaries / sizeof binaries[0]; k++) {
    begin();
    for (int i = 0; i < VECTORS; i++) for (int j = 0; j < VECTORS; j++) {
      v128_t r = binaries[k].f(in(i), in(j));
      if (binaries[k].kind) mix_f(r, binaries[k].kind); else mix_v(r);
    }
    end(binaries[k].name);
  }
  for (unsigned k = 0; k < sizeof unaries / sizeof unaries[0]; k++) {
    begin();
    for (int i = 0; i < VECTORS; i++) {
      v128_t r = unaries[k].f(in(i));
      if (unaries[k].kind) mix_f(r, unaries[k].kind); else mix_v(r);
    }
    end(unaries[k].name);
  }
  for (unsigned k = 0; k < sizeof shifts / sizeof shifts[0]; k++) {
    begin();
    for (int i = 0; i < VECTORS; i++) for (unsigned c = 0; c < sizeof counts / sizeof counts[0]; c++) mix_v(shifts[k].f(in(i), counts[c]));
    end(shifts[k].name);
  }
  bitselect_and_reductions();
  lanes();
  shuffles();
  memory_ops();
  printf("total %llu\n", (unsigned long long)total);
  return 0;
}
