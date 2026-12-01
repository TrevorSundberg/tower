// Platform entry for one unchanged Tower script. The main thread owns the
// AppKit window and drawable. Tower records, submits and reads the frame.
#import <AppKit/AppKit.h>
#import <Metal/Metal.h>
#import <IOKit/IOKitLib.h>
#import <QuartzCore/CAMetalLayer.h>
#import <QuartzCore/CATransaction.h>
#include <stdio.h>

extern void tower_main(void);
static NSWindow *window;
static id<CAMetalDrawable> drawable;
static const char *capture_path;

const char *window_capture_path(void) { return capture_path; }

static void report_device(id<MTLDevice> device) {
    printf("Metal adapter=%s registryID=%llu\n", device.name.UTF8String, (unsigned long long)device.registryID);
    io_service_t service = IOServiceGetMatchingService(MACH_PORT_NULL, IORegistryEntryIDMatching(device.registryID));
    if (!service) { puts("No IOKit service matched the Metal registry ID"); return; }
    io_name_t driver;
    if (IOObjectGetClass(service, driver) == KERN_SUCCESS) printf("Selected IOKit class=%s\n", driver);
    id bundle = CFBridgingRelease(IORegistryEntryCreateCFProperty(service, CFSTR("CFBundleIdentifier"), NULL, 0));
    if ([bundle isKindOfClass:NSString.class]) printf("Selected driver bundle=%s\n", [(NSString *)bundle UTF8String]);
    IOObjectRelease(service);
}

id<CAMetalDrawable> window_drawable(unsigned width, unsigned height) {
    if (window || !NSScreen.mainScreen) return nil;
    id<MTLDevice> device = MTLCreateSystemDefaultDevice();
    if (!device) return nil;
    NSRect content = NSMakeRect(0, 0, width, height);
    window = [[NSWindow alloc] initWithContentRect:content
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
        backing:NSBackingStoreBuffered defer:NO];
    window.releasedWhenClosed = NO;
    window.title = @"Tower Metal";
    CAMetalLayer *layer = [CAMetalLayer layer];
    layer.device = device;
    layer.pixelFormat = MTLPixelFormatBGRA8Unorm;
    layer.framebufferOnly = capture_path == NULL;
    NSView *view = [[NSView alloc] initWithFrame:content];
    view.layer = layer;
    view.wantsLayer = YES;
    window.contentView = view;
    [window center];
    [window makeKeyAndOrderFront:nil];
    [window displayIfNeeded];
    layer.drawableSize = CGSizeMake(width, height);
    [CATransaction flush];
    drawable = [layer nextDrawable];
    report_device(device);
    printf("Metal drawable=%ux%u\n", width, height);
    fflush(stdout);
    return drawable;
}

static void pump_event(void) {
    @autoreleasepool {
        NSEvent *event = [NSApp nextEventMatchingMask:NSEventMaskAny
            untilDate:[NSDate dateWithTimeIntervalSinceNow:0.05] inMode:NSDefaultRunLoopMode dequeue:YES];
        if (event) [NSApp sendEvent:event];
        [NSApp updateWindows];
    }
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc > 2) { fprintf(stderr, "usage: %s [output.rgba]\n", argv[0]); return 2; }
        capture_path = argc == 2 ? argv[1] : NULL;
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        [NSApp finishLaunching];
        tower_main();
        CFTimeInterval deadline = CACurrentMediaTime() + 5.0;
        while (drawable && drawable.presentedTime == 0 && CACurrentMediaTime() < deadline) pump_event();
        if (!drawable || drawable.presentedTime == 0) {
            fprintf(stderr, "No presented-time receipt for the Metal drawable\n"); return 1;
        }
        printf("Metal drawable presentedTime=%.9f\n", drawable.presentedTime);
        drawable = nil;
        while (!capture_path && window.visible) pump_event();
        [window close];
        return 0;
    }
}
