// Independent SDK reference linked to the exact Cocoa entry used by the guests.
#import <Metal/Metal.h>
#import <QuartzCore/CAMetalLayer.h>
#include <stdio.h>
#include <stdlib.h>

extern id<CAMetalDrawable> window_drawable(unsigned width, unsigned height);
extern const char *window_capture_path(void);

static void fail(const char *reason) { fprintf(stderr, "Metal SDK control: %s\n", reason); exit(2); }

void tower_main(void) {
    const NSUInteger width = 720, height = 450;
    id<CAMetalDrawable> drawable = window_drawable(width, height);
    id<MTLTexture> target = drawable.texture;
    if (target.width != width || target.height != height || target.pixelFormat != MTLPixelFormatBGRA8Unorm)
        fail("unexpected drawable");
    id<MTLCommandQueue> queue = [target.device newCommandQueue];
    id<MTLCommandBuffer> command = [queue commandBuffer];
    MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor renderPassDescriptor];
    pass.colorAttachments[0].texture = target;
    pass.colorAttachments[0].loadAction = MTLLoadActionClear;
    pass.colorAttachments[0].storeAction = MTLStoreActionStore;
    pass.colorAttachments[0].clearColor = MTLClearColorMake(1, 0, 1, 1);
    id<MTLRenderCommandEncoder> render = [command renderCommandEncoderWithDescriptor:pass];
    if (!render) fail("cannot encode clear");
    [render endEncoding];

    // Match Tower's drawable-to-shared-buffer blit, including the 256-byte row alignment.
    const NSUInteger row = width * 4, pitch = (row + 255) & ~(NSUInteger)255;
    id<MTLBuffer> buffer = [target.device newBufferWithLength:pitch * height options:MTLResourceStorageModeShared];
    id<MTLBlitCommandEncoder> blit = [command blitCommandEncoder];
    if (!buffer || !blit) fail("cannot encode readback");
    [blit copyFromTexture:target sourceSlice:0 sourceLevel:0 sourceOrigin:MTLOriginMake(0, 0, 0)
        sourceSize:MTLSizeMake(width, height, 1) toBuffer:buffer destinationOffset:0
        destinationBytesPerRow:pitch destinationBytesPerImage:0];
    [blit endEncoding];
    [command presentDrawable:drawable];
    [command commit];
    [command waitUntilCompleted];
    if (command.status != MTLCommandBufferStatusCompleted)
        fail(command.error.localizedDescription.UTF8String ?: "command buffer failed");
    puts("Metal SDK command buffer completed");
    const unsigned char *bytes = buffer.contents;
    const char *path = window_capture_path();
    FILE *file = path ? fopen(path, "wb") : NULL;
    if (!bytes || !file) fail("cannot save the drawable");
    // Opaque magenta has identical RGBA and BGRA bytes.
    for (NSUInteger y = 0; y < height; ++y)
        if (fwrite(bytes + y * pitch, 1, row, file) != row) fail("short drawable write");
    if (fclose(file)) fail("drawable close failed");
}
