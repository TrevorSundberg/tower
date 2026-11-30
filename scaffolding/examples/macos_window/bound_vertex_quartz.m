// WindowServer identity, input and profile functions are shared with the game observer.
#define observe observe_bound_vertex
#define received_returns vertex_drained
#include "quartz_window.m"
#include <mach/machine.h>

static NSBitmapImageRep *desktop;

bool mac_desktop_png(const char *name, const MacFrame *frame) {
    @autoreleasepool {
        NSRunningApplication *app = [NSRunningApplication runningApplicationWithProcessIdentifier:gamePID];
        printf("%s running_cpu_type=%ld expected_arm64=%d\n", name, (long)app.executableArchitecture, CPU_TYPE_ARM64);
        if (!app || app.executableArchitecture != CPU_TYPE_ARM64) return false;
        if (frame->display != CGMainDisplayID()) {
            fputs("desktop capture requires the game on the main display\n", stderr); return false;
        }
        NSString *path = [@(name) stringByAppendingPathExtension:@"png"];
        NSTask *task = [NSTask new];
        task.executableURL = [NSURL fileURLWithPath:@"/usr/sbin/screencapture"];
        task.arguments = @[@"-x", @"-D", @"1", path];
        NSError *error = nil;
        if (![task launchAndReturnError:&error]) {
            fprintf(stderr, "screencapture: %s\n", error.localizedDescription.UTF8String); return false;
        }
        [task waitUntilExit];
        if (task.terminationStatus) { fprintf(stderr, "screencapture exit %d\n", task.terminationStatus); return false; }
        desktop = [NSBitmapImageRep imageRepWithData:[NSData dataWithContentsOfFile:path]];
        NSData *icc = [desktop valueForProperty:NSImageColorSyncProfileData];
        NSData *display = gameScreen.colorSpace.ICCProfileData;
        printf("%s display_profile=%s display_icc=%s capture_icc=%s PNG=%ldx%ld alpha=%d\n",
            name, gameScreen.colorSpace.localizedName.UTF8String, profileDigest(display).UTF8String ?: "missing",
            profileDigest(icc).UTF8String ?: "missing", (long)desktop.pixelsWide, (long)desktop.pixelsHigh, desktop.hasAlpha);
        if (!icc.length || ![icc isEqualToData:display]) { fputs("missing or mismatched capture ICC profile\n", stderr); return false; }
        if (![icc writeToFile:[@(name) stringByAppendingPathExtension:@"icc"] atomically:YES]) return false;
        return desktop.colorSpace.colorSpaceModel == NSColorSpaceModelRGB && desktop.bitsPerSample == 8 &&
            desktop.samplesPerPixel == (desktop.hasAlpha ? 4 : 3) &&
            desktop.pixelsWide == frame->dw && desktop.pixelsHigh == frame->dh;
    }
}

// Read unconverted RGB channel values in PNG raster order. Composited alpha is outside the oracle.
bool mac_desktop_row(int x, int y, int width, uint32_t *out) {
    if (x < 0 || y < 0 || width <= 0 || (NSInteger)x + width > desktop.pixelsWide || y >= desktop.pixelsHigh) return false;
    NSUInteger channels[4];
    NSUInteger *rgb = channels + (desktop.hasAlpha && (desktop.bitmapFormat & NSBitmapFormatAlphaFirst) ? 1 : 0);
    for (int i = 0; i < width; i++) {
        [desktop getPixel:channels atX:x+i y:y];
        out[i] = (uint32_t)(rgb[0] | rgb[1] << 8 | rgb[2] << 16);
    }
    return true;
}
