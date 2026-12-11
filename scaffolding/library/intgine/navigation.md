# Standalone Intgine navigation

The version 4 bundle maps gameplay modes and match formats to opaque mesh bytes. The version 3 mesh is an immutable typed asset. A checked mesh view borrows the encoded storage for the duration of the query. Tower callers can use `navigation_find_path` in `navigation_path.tower` with that view. The returned path owns its six corner slots.

The routing table stores one byte per destination and starting polygon. An absent table selects heap search. Both routes use signed Q32.32 costs and deterministically retain the first predecessor for equal costs. The search can report a nearby reachable polygon. Paths that fill all six slots before finishing retain their partial corners and incomplete status.

## Native ABI v1

The Linux x86-64 shared library exports these C functions. Every coordinate, offset and cost is a signed raw Q32.32 word.

```c
typedef struct IntgineNavHandle IntgineNavHandle;
int32_t intgine_navigation_open_v1(const uint8_t *asset, uint32_t size, IntgineNavHandle **out);
int32_t intgine_navigation_find_v1(IntgineNavHandle *handle, int64_t sx, int64_t sy,
    int64_t dx, int64_t dy, int64_t portal_cost, int64_t ox, int64_t oy, uint8_t *out, uint32_t capacity);
int32_t intgine_navigation_visible_v1(IntgineNavHandle *handle, int64_t sx, int64_t sy,
    int64_t dx, int64_t dy, int32_t layers);
void intgine_navigation_close_v1(IntgineNavHandle *handle);
```

Initialize the handle slot to null. Open copies the encoded bytes, checks the schema and payload digest, then validates the navigation arrays. It returns 1 on success. The caller can immediately release the original bytes. Find returns 1 for a completed query, including a valid incomplete or nearest-reachable path. A zero return preserves the caller's output. Supply at least 162 writable bytes. Multiple callers can read a live handle using independent output buffers. Join them before closing the handle once.

Visibility returns 1 for a clear segment, 0 for an obstruction on a selected layer and -1 for a null handle. It reads the same mesh as pathfinding and keeps the visited set private to the call.

| Byte offset | Packed little-endian value |
| ---: | --- |
| 0 | Six 20-byte corners. Each holds signed 64-bit x and y and a signed 32-bit one-based portal link, or zero for an ordinary corner. |
| 120 | The requested destination x and y |
| 136 | Portal cost |
| 144 | Four signed 32-bit fields in order, count, index, target polygon and source polygon |
| 160 | Signed 16-bit status, with 0 incomplete, 1 complete and 2 nearest reachable |

Build on Linux x86-64 from the repository root with the pinned bootstrap and LLVM 19. The output directory belongs to the caller.

```sh
set -eu
out=$(mktemp -d)
export PATH="/usr/lib/llvm-19/bin:$PATH"
bootstrap/linux-x64/towerc scaffolding/library/intgine/navigation_abi.tower \
  --library --emit llvm-optimized --target x86_64-unknown-linux-gnu --cc clang-19 --jobs 1 -o "$out/navigation.ll"
llvm-link "$out/navigation.ll" bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o "$out/linked.bc"
opt -passes='internalize,globaldce,default<O2>' \
  -internalize-public-api-list=intgine_navigation_open_v1,intgine_navigation_find_v1,intgine_navigation_visible_v1,intgine_navigation_close_v1 \
  "$out/linked.bc" -o "$out/public.bc"
llc -relocation-model=pic -filetype=obj "$out/public.bc" -o "$out/navigation.o"
clang-19 -shared -Wl,-z,defs -Wl,-soname,libintgine_navigation.so.1 \
  "$out/navigation.o" -o "$out/libintgine_navigation.so.1"
nm -D --defined-only "$out/libintgine_navigation.so.1"
```

The normal Jenkins native language stage compiles and runs the projection, routing and path fixtures in `scaffolding/benchmarks/intgine/crude_port`. To reproduce a particular reference trace, compile the corresponding checker using the native bootstrap and set its environment variable to 1.

| Checker | Managed input stream | Tower output stream |
| --- | --- | --- |
| `bake_visibility_check.tower` | `INTGINE_BAKE_GRID_INPUTS` | `INTGINE_BAKE_GRID_TRACE` |
| `navigation_projection_check.tower` | `INTGINE_PROJECTION_INPUTS` | `INTGINE_PROJECTION_TRACE` |
| `navigation_routes_check.tower` | `INTGINE_ROUTE_INPUTS` | `INTGINE_ROUTE_TRACE` |
| `navigation_visibility_check.tower` | `INTGINE_VISIBILITY_INPUTS` | `INTGINE_VISIBILITY_TRACE` |
| `navigation_path_check.tower` | `INTGINE_PATH_INPUTS` | `INTGINE_PATH_TRACE` for fields, `INTGINE_PATH_ABI_TRACE` for packed native results |

Set one stream variable per invocation. Each fixture also checks the checksum of the matching output from the pinned C# reference. The mesh inputs, costs and points are generated. A complete running match, level baking, gameplay scheduling and Unity Editor integration are separate verification tasks.

## Visibility bucket baking

`navigation_bake_visibility.tower` builds the two arrays used by the visibility query. It validates the grid and shape span, finds each shape's overlapping cell range with two binary searches per axis, counts each bucket, then fills the buckets in reverse shape order so indices remain ascending. The builder publishes a new grid only after all allocations and shape reads succeed. `bake_navigation_mesh_visibility` applies the same operation to the packed mesh asset and reacquires the root pointer after a reserve can move the payload.

The checker covers empty and coincident shape spans, signed fixed-point limits, exact cell seams, the 65,536-cell limit, invalid dimensions and cell sizes, null shape storage, and truncated packed spans. Its default output checksum is `2641455544`. The archived Intgine measurement at reference commit `5dee413fc366e7fd30d2958c08d57198a05d19e8` matched 287,500 offset and index bytes across 67 generated grids. The local Tower run reproduces the result stream SHA-256 `4175155c5418a0d68c35db248df19b47bf9369ba79cc385800a13fb72773ab4a`.
