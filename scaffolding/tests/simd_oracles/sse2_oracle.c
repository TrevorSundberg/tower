// Oracle for library.sse2: the real x86 SSE2 (and SSE4.1 pinsrd) intrinsics,
// run natively. Prints one FNV-1a digest per intrinsic over the same 23
// edge-case vectors as simd128_oracle.c, in the order of sse2_test.tower.
// Build: clang-19 -O1 -msse4.1 sse2_oracle.c -o sse2_oracle
#include <emmintrin.h>
#include <smmintrin.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define VECTORS 23
static uint8_t inputs[VECTORS][16];
static uint64_t hash;
static uint64_t total = 1469598103934665603ull;

static void begin(void) { hash = 1469598103934665603ull; }
static void mix(const void *data, int length) {
  const uint8_t *p = data;
  for (int i = 0; i < length; i++) { hash ^= p[i]; hash *= 1099511628211ull; }
}
static void end(void) { printf("%llu\n", (unsigned long long)hash); total ^= hash; total *= 1099511628211ull; }
static __m128i in(int i) { return _mm_loadu_si128((const __m128i *)inputs[i]); }
static void mix_v(__m128i v) { uint8_t b[16]; _mm_storeu_si128((__m128i *)b, v); mix(b, 16); }

static void mix_f(__m128i v) {
  uint32_t b[4]; _mm_storeu_si128((__m128i *)b, v);
  for (int i = 0; i < 4; i++) if ((b[i] & 0x7fffffffu) > 0x7f800000u) b[i] = 0x7fc00000u;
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
    {0x00000000u, 0x80000000u, 0x3f800000u, 0xbf800000u},
    {0x3f000000u, 0x3fc00000u, 0x40200000u, 0xc0200000u},
    {0x7f800000u, 0xff800000u, 0x7fc00000u, 0xffc00123u},
    {0x00000001u, 0x7f7fffffu, 0x4f000000u, 0xcf000001u},
    {0x4f800000u, 0xd0153f2du, 0x4b800001u, 0x3effffffu}};
  for (int k = 0; k < 5; k++) memcpy(inputs[12 + k], f[k], 16);
  uint64_t g[6][2] = {
    {0x0000000000000000ull, 0x8000000000000000ull},
    {0x3ff8000000000000ull, 0xc004000000000000ull},
    {0x7ff0000000000000ull, 0x7ff8000000000000ull},
    {0x0000000000000001ull, 0x7fefffffffffffffull},
    {0x41dfffffffe00000ull, 0xc1e00000001ccccdull},
    {0x41efffffffffcccdull, 0xbfeccccccccccccdull}};
  for (int k = 0; k < 6; k++) memcpy(inputs[17 + k], g[k], 16);
}

typedef __m128i (*binary)(__m128i, __m128i);
#define WRAP(name) static __m128i wrap_##name(__m128i a, __m128i b) { return _mm_##name(a, b); }
#define LIST(X) X(and_si128) X(or_si128) X(xor_si128) X(andnot_si128) \
  X(sub_epi8) X(adds_epu8) X(subs_epu8) X(avg_epu8) X(min_epu8) X(max_epu8) X(cmpeq_epi8) X(cmpgt_epi8) \
  X(add_epi16) X(sub_epi16) X(adds_epu16) X(subs_epu16) X(mullo_epi16) X(mulhi_epu16) X(mulhi_epi16) X(avg_epu16) \
  X(min_epi16) X(max_epi16) X(cmpeq_epi16) X(cmpgt_epi16) X(cmplt_epi16) \
  X(add_epi32) X(sub_epi32) X(add_epi64) X(mul_epu32) X(madd_epi16) \
  X(packus_epi16) X(packs_epi16) X(packs_epi32) X(unpacklo_epi8) X(unpackhi_epi8) X(unpacklo_epi16) X(unpackhi_epi16) \
  X(unpacklo_epi32) X(unpackhi_epi32) X(unpacklo_epi64) X(unpackhi_epi64) X(sad_epu8)
LIST(WRAP)
#define ENTRY(name) wrap_##name,
static const binary binaries[] = { LIST(ENTRY) };
static const int counts[] = {0, 1, 3, 7, 8, 15, 16, 17, 31, 32, 33, 64, 255};

int main(void) {
  setup();
  for (unsigned k = 0; k < sizeof binaries / sizeof binaries[0]; k++) {
    begin();
    for (int i = 0; i < VECTORS; i++) for (int j = 0; j < VECTORS; j++) mix_v(binaries[k](in(i), in(j)));
    end();
  }
  // Variable counts use the register forms, which have the immediate forms' semantics.
  begin();
  for (int i = 0; i < VECTORS; i++) for (unsigned c = 0; c < sizeof counts / sizeof counts[0]; c++) {
    __m128i n = _mm_cvtsi32_si128(counts[c]);
    mix_v(_mm_sll_epi16(in(i), n)); mix_v(_mm_srl_epi16(in(i), n)); mix_v(_mm_sra_epi16(in(i), n));
    mix_v(_mm_sll_epi32(in(i), n)); mix_v(_mm_srl_epi32(in(i), n)); mix_v(_mm_sra_epi32(in(i), n));
  }
  end();
  begin();
  for (int i = 0; i < VECTORS; i++) {
    __m128i a = in(i);
#define BYTES(n) mix_v(_mm_srli_si128(a, n)); mix_v(_mm_slli_si128(a, n));
    BYTES(0) BYTES(1) BYTES(2) BYTES(3) BYTES(4) BYTES(5) BYTES(6) BYTES(7) BYTES(8)
    BYTES(9) BYTES(10) BYTES(11) BYTES(12) BYTES(13) BYTES(14) BYTES(15) BYTES(16) BYTES(17)
  }
  end();
  begin();
  for (int i = 0; i < VECTORS; i++) {
    __m128i a = in(i);
#define SHUFFLE(m) mix_v(_mm_shuffle_epi32(a, m)); mix_v(_mm_shufflelo_epi16(a, m)); mix_v(_mm_shufflehi_epi16(a, m));
    SHUFFLE(0x00) SHUFFLE(0x1b) SHUFFLE(0x4e) SHUFFLE(0xb1) SHUFFLE(0xe4) SHUFFLE(0xff) SHUFFLE(0x39) SHUFFLE(0x93)
  }
  end();
  begin();
  for (int i = 0; i < VECTORS; i++) {
    __m128i a = in(i), b = in((i + 3) % VECTORS);
    int32_t v = _mm_cvtsi128_si32(b);
#define LANE16(k) { int32_t e = _mm_extract_epi16(a, k); mix(&e, 4); mix_v(_mm_insert_epi16(a, v, k)); }
    LANE16(0) LANE16(1) LANE16(2) LANE16(3) LANE16(4) LANE16(5) LANE16(6) LANE16(7)
#define LANE32(k) mix_v(_mm_insert_epi32(a, v, k));
    LANE32(0) LANE32(1) LANE32(2) LANE32(3)
    int32_t m = _mm_movemask_epi8(a); mix(&m, 4);
    int32_t s = _mm_cvtsi128_si32(a); mix(&s, 4);
    mix_v(_mm_cvtsi32_si128(v));
    mix_v(_mm_set1_epi8((char)_mm_extract_epi16(a, 1))); mix_v(_mm_set1_epi16((short)_mm_extract_epi16(a, 2)));
    mix_v(_mm_set1_epi32(v)); mix_v(_mm_set_epi32(v, -1, s, 7)); mix_v(_mm_setzero_si128());
    mix_f(_mm_castps_si128(_mm_mul_ps(_mm_castsi128_ps(a), _mm_castsi128_ps(b))));
    mix_v(_mm_castps_si128(_mm_cvtepi32_ps(a)));
  }
  end();
  static uint8_t memory[64];
  seed = 4242; for (int i = 0; i < 64; i++) memory[i] = next_byte();
  begin();
  for (int o = 0; o < 48; o++) {
    uint8_t out[64]; memset(out, 0, 64);
    mix_v(_mm_loadu_si128((const __m128i *)(memory + o))); mix_v(_mm_loadl_epi64((const __m128i *)(memory + o)));
    _mm_storeu_si128((__m128i *)(out + o), in(o % VECTORS)); _mm_storel_epi64((__m128i *)(out + (o + 7) % 48), in((o + 1) % VECTORS));
    mix(out, 64);
  }
  end();
  printf("%llu\n", (unsigned long long)total);
  return 0;
}
