// Darwin classifies homogeneous floating aggregates and indirect results
// differently from Tower's internal struct convention. Keep these calls in
// the SDK's Objective-C type system. All encoding and submission is in Tower.
#import <Metal/Metal.h>
#import <TargetConditionals.h>
#if !defined(__arm64__) || !TARGET_OS_OSX
#error The Tower Metal provider requires arm64 macOS.
#endif

void tower_metal_clear_color(MTLRenderPassColorAttachmentDescriptor *attachment,
                             double red, double green, double blue) {
    attachment.clearColor = MTLClearColorMake(red, green, blue, 1.0);
}

void tower_metal_group_limits(id<MTLDevice> device, MTLSize *limits) {
    *limits = device.maxThreadsPerThreadgroup;
}
