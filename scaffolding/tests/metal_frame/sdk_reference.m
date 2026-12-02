// Independent code-generation reference. The compiler selects method
// signatures, argument locations and selectors from the installed Metal SDK.
#import <Metal/Metal.h>
#import <stddef.h>

_Static_assert(MTLFunctionTypeKernel == 3, "kernel function type");
_Static_assert(sizeof(MTLSize) == 24 && offsetof(MTLSize, depth) == 16, "MTLSize ABI");
_Static_assert(sizeof(MTLRegion) == 48 && offsetof(MTLRegion, size) == 24, "MTLRegion ABI");
_Static_assert(sizeof(MTLClearColor) == 32 && sizeof(MTLScissorRect) == 32, "attachment ABI");
_Static_assert(sizeof(MTLDrawPrimitivesIndirectArguments) == 16, "indirect ABI");
_Static_assert(MTLPixelFormatRGBA8Unorm == 70 && MTLPixelFormatBGRA8Unorm == 80 && MTLPrimitiveTypeTriangle == 3, "render enums");
_Static_assert(MTLVertexFormatShort2 == 16 && MTLVertexFormatUInt == 36 && MTLVertexFormatFloat == 28, "vertex formats");
_Static_assert(MTLStorageModeShared == 0 && MTLTextureUsageRenderTarget == 4, "storage enums");
_Static_assert(MTLLoadActionClear == 2 && MTLStoreActionStore == 1 && MTLCommandBufferStatusCompleted == 4, "command enums");

void sdk_draw(id<MTLRenderCommandEncoder> encoder, MTLPrimitiveType primitive,
              unsigned vertices, unsigned instances, unsigned first, unsigned base) {
    [encoder drawPrimitives:primitive vertexStart:first vertexCount:vertices instanceCount:instances baseInstance:base];
}

void sdk_indirect(id<MTLRenderCommandEncoder> encoder, MTLPrimitiveType primitive, id<MTLBuffer> buffer, NSUInteger offset) {
    [encoder drawPrimitives:primitive indirectBuffer:buffer indirectBufferOffset:offset];
}

void sdk_dispatch(id<MTLComputeCommandEncoder> encoder, unsigned x, unsigned y, unsigned z, const MTLSize *local) {
    [encoder dispatchThreadgroups:MTLSizeMake(x, y, z) threadsPerThreadgroup:*local];
}

void sdk_read(id<MTLTexture> texture, void *dst, NSUInteger pitch, const MTLRegion *region) {
    [texture getBytes:dst bytesPerRow:pitch fromRegion:*region mipmapLevel:0];
}

void sdk_scissor(id<MTLRenderCommandEncoder> encoder, const MTLScissorRect *rect) {
    [encoder setScissorRect:*rect];
}

void sdk_capture(id<MTLBlitCommandEncoder> blit, id<MTLTexture> source, MTLSize extent,
                 id<MTLBuffer> buffer, NSUInteger pitch) {
    [blit copyFromTexture:source sourceSlice:0 sourceLevel:0 sourceOrigin:MTLOriginMake(0, 0, 0)
               sourceSize:extent toBuffer:buffer destinationOffset:0 destinationBytesPerRow:pitch
               destinationBytesPerImage:0];
}

void sdk_draw_batch(id<MTLRenderCommandEncoder> encoder, unsigned draws) {
    for (unsigned i = 0; i < draws; ++i) {
        [encoder drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3 instanceCount:1 baseInstance:0];
    }
}

#ifdef TOWER_METAL_INDIRECT_APP
extern void tower_main(void);
int main(void) {
    @autoreleasepool { tower_main(); }
    return 0;
}
#else
int tower_metal_fixture(int argc, char **argv);
#ifdef TOWER_METAL_WORD_RECEIPT
extern void tower_main(void);
const char *word_receipt_pin(void) { return TOWER_METAL_WORD_RECEIPT; }
#ifdef TOWER_INDEXED_MEMORY_PIN
const char *indexed_memory_pin(void) { return TOWER_INDEXED_MEMORY_PIN; }
#endif
#endif
int main(int argc, char **argv) {
    @autoreleasepool {
#ifdef TOWER_METAL_WORD_RECEIPT
        if (argc == 1) { tower_main(); return 0; }
#endif
        return tower_metal_fixture(argc, argv);
    }
}
#endif
