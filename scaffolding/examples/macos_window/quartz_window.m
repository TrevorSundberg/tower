// macOS API boundary for the Tower observer. No code loads into the game.
#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <CommonCrypto/CommonDigest.h>
#include <stdbool.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

typedef struct {
    int32_t x, y, w, h, dx, dy, dw, dh;
    uint32_t display, window;
    int32_t titled_inset;
} MacFrame;
typedef struct { int32_t mode, w, h, changes, pulses; bool presented; uint32_t color; } GameFrame;
typedef struct { int32_t w, h; uint32_t raw_left, raw_right, left, right, blue, wanted; } Samples;

extern int32_t observe(int32_t floating, bool input, bool capture);
extern bool received_returns(const char *path, bool held);
extern bool check_png(const char *path, const char *digest, uint32_t wanted);
static pid_t gamePID;
static CGWindowID gameWindow;
static CGFloat backingScale;
static int32_t additionalWindowLayer; // Normal by default. Exclusive Cocoa windows can be above the menu.
static NSScreen *gameScreen;
static bool captureDisplay;

bool mac_frame(MacFrame *out) {
    @autoreleasepool {
        // AppKit refreshes time-varying application state on main run-loop turns.
        CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.001, true);
        if (NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier != gamePID) return false;
        NSArray *windows = CFBridgingRelease(CGWindowListCopyWindowInfo(
            kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements, kCGNullWindowID));
        for (NSDictionary *win in windows) {
            int layer = [win[(__bridge NSString *)kCGWindowLayer] intValue];
            if ([win[(__bridge NSString *)kCGWindowOwnerPID] intValue] != gamePID ||
                (layer != 0 && layer != additionalWindowLayer) || [win[(__bridge NSString *)kCGWindowAlpha] doubleValue] <= 0) continue;
            CGWindowID wid = [win[(__bridge NSString *)kCGWindowNumber] unsignedIntValue];
            if (gameWindow && gameWindow != wid) continue;
            CGRect bounds;
            if (!CGRectMakeWithDictionaryRepresentation((__bridge CFDictionaryRef)win[(__bridge NSString *)kCGWindowBounds], &bounds)) continue;
            for (NSScreen *screen in NSScreen.screens) {
                CGDirectDisplayID display = [screen.deviceDescription[@"NSScreenNumber"] unsignedIntValue];
                CGRect desktop = CGDisplayBounds(display);
                if (!CGRectContainsPoint(desktop, CGPointMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds)))) continue;
                CGFloat s = screen.backingScaleFactor;
                NSWindowStyleMask style = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                    NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable;
                NSRect client = [NSWindow contentRectForFrameRect:bounds styleMask:style];
                *out = (MacFrame){lround(bounds.origin.x*s), lround(bounds.origin.y*s),
                    lround(bounds.size.width*s), lround(bounds.size.height*s),
                    lround(desktop.origin.x*s), lround(desktop.origin.y*s),
                    lround(desktop.size.width*s), lround(desktop.size.height*s), display, wid,
                    lround((bounds.size.height - client.size.height)*s)};
                if (!gameWindow && additionalWindowLayer) printf("exclusive observer window layer=%d\n", layer);
                if (!gameWindow) printf("PID %d window %u display %u (%s) backingScaleFactor %.3f\n",
                    gamePID, wid, display, screen.localizedName.UTF8String, s);
                gameWindow = wid; backingScale = s; gameScreen = screen;
                return true;
            }
        }
        return false;
    }
}

void mac_record(const char *phase, const MacFrame *f, const GameFrame *g) {
    printf("%s window=%u display=%u outer_px=%d,%d %dx%d display_px=%d,%d %dx%d "
           "effective_window_mode=%d drawable=%dx%d top_inset_px=%d titled_inset_px=%d mode_changes=%d color_pulses=%d\n",
        phase, f->window, f->display, f->x, f->y, f->w, f->h, f->dx, f->dy, f->dw, f->dh,
        g->mode, g->w, g->h, f->h - g->h, f->titled_inset, g->changes, g->pulses);
    if (backingScale > 0) printf("client_points=%.2f,%.2f %.2fx%.2f scale=%.2f foreground_pid=%d\n",
        f->x/backingScale, (f->y + f->h - g->h)/backingScale, g->w/backingScale, g->h/backingScale,
        backingScale, NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier);
}

bool mac_key(uint32_t code, bool down, bool option) {
    CGEventRef e = CGEventCreateKeyboardEvent(NULL, (CGKeyCode)code, down);
    if (!e) { fputs("CGEventCreateKeyboardEvent failed\n", stderr); return false; }
    // Cocoa sends modifier changes through flagsChanged. SDL tracks that
    // state separately from the Return event's modifierFlags.
    if (code == 58) CGEventSetType(e, kCGEventFlagsChanged);
    CGEventSetFlags(e, option ? kCGEventFlagMaskAlternate : 0);
    CGEventPostToPid(gamePID, e);
    CFRelease(e);
    printf("posted to pid=%d key=%u down=%d option=%d\n", gamePID, code, down, option);
    return true;
}


void mac_result(const char *phase, const char *check, bool passed) {
    printf("%s %s=%s\n", phase, check, passed ? "PASS" : "FAIL");
}

static NSString *profileDigest(NSData *data) {
    if (!data.length || data.length > UINT32_MAX) return nil;
    unsigned char bytes[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes, (CC_LONG)data.length, bytes);
    NSMutableString *digest = [NSMutableString stringWithCapacity:2 * sizeof bytes];
    for (size_t i = 0; i < sizeof bytes; i++) [digest appendFormat:@"%02x", bytes[i]];
    return digest;
}

static bool convertSwatch(NSColorSpace *source, uint32_t rgb, uint32_t *out) {
    CGFloat v[] = {(rgb & 255)/255., ((rgb >> 8) & 255)/255., ((rgb >> 16) & 255)/255., 1};
    NSColor *sourceColor = [NSColor colorWithColorSpace:source components:v count:4];
    NSColor *c = [sourceColor colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
    if (!c || !(c.redComponent >= 0 && c.redComponent <= 1 && c.greenComponent >= 0 &&
                c.greenComponent <= 1 && c.blueComponent >= 0 && c.blueComponent <= 1)) return false;
    *out = lround(c.redComponent*255) | (lround(c.greenComponent*255) << 8) | (lround(c.blueComponent*255) << 16);
    return true;
}

static bool readPixel(NSBitmapImageRep *image, NSInteger x, uint32_t *out) {
    NSUInteger channels[4] = {0};
    [image getPixel:channels atX:x y:image.pixelsHigh/2];
    bool alphaFirst = image.hasAlpha && (image.bitmapFormat & NSBitmapFormatAlphaFirst);
    if (image.hasAlpha && channels[alphaFirst ? 0 : 3] != 255) return false;
    NSUInteger *rgb = channels + (alphaFirst ? 1 : 0);
    *out = rgb[0] | (rgb[1] << 8) | (rgb[2] << 16);
    return true;
}

bool mac_decode(const char *file, const char *reference, uint32_t blue, uint32_t wanted, Samples *out) {
    @autoreleasepool {
        NSImageRep *rep = [NSBitmapImageRep imageRepWithContentsOfFile:@(file)];
        if (![rep isKindOfClass:NSBitmapImageRep.class]) { fputs("PNG decode failed\n", stderr); return false; }
        NSBitmapImageRep *im = (NSBitmapImageRep *)rep;
        NSData *tag = [im valueForProperty:NSImageColorSyncProfileData];
        NSString *digest = profileDigest(tag);
        printf("%s PNG_ICC_SHA256=%s reference_ICC_SHA256=%s\n", file, digest.UTF8String ?: "missing", reference);
        if (!digest || strcmp(digest.UTF8String, reference)) {
            fputs("missing or mismatched capture ICC profile\n", stderr); return false;
        }
        NSColorSpace *source = [[NSColorSpace alloc] initWithICCProfileData:tag];
        if (!source || source.colorSpaceModel != NSColorSpaceModelRGB || im.bitsPerSample != 8 ||
            im.samplesPerPixel != (im.hasAlpha ? 4 : 3) || im.pixelsWide < 8 || im.pixelsHigh < 8) {
            fputs("expected tagged 8-bit RGB or RGBA capture\n", stderr); return false;
        }
        *out = (Samples){.w = (int32_t)im.pixelsWide, .h = (int32_t)im.pixelsHigh};
        if (!readPixel(im, im.pixelsWide/8, &out->raw_left) ||
            !readPixel(im, im.pixelsWide*7/8, &out->raw_right) ||
            !convertSwatch(source, out->raw_left, &out->left) || !convertSwatch(source, out->raw_right, &out->right) ||
            !convertSwatch(source, blue, &out->blue) || !convertSwatch(source, wanted, &out->wanted)) {
            fputs("opacity or sRGB conversion failed\n", stderr); return false;
        }
        printf("%s capture=%dx%d source=%s packed_BBGGRR raw=%06x,%06x expected=%06x,%06x "
               "actual_sRGB=%06x,%06x expected_sRGB=%06x,%06x\n", file, out->w, out->h,
            source.localizedName.UTF8String, out->raw_left, out->raw_right, blue, wanted,
            out->left, out->right, out->blue, out->wanted);
        return true;
    }
}

bool mac_capture(const char *phase, uint32_t blue, uint32_t wanted, Samples *out) {
    @autoreleasepool {
        NSString *path = [NSString stringWithFormat:@"%s-latest.png", phase];
        MacFrame f;
        if (!mac_frame(&f)) { fputs("game window lost foreground or display association during capture\n", stderr); return false; }
        NSTask *task = [NSTask new];
        task.executableURL = [NSURL fileURLWithPath:@"/usr/sbin/screencapture"];
        if (captureDisplay) {
            NSUInteger index = [NSScreen.screens indexOfObject:gameScreen];
            if (index == NSNotFound) { fputs("capture screen disappeared\n", stderr); return false; }
            printf("screencapture display_index=%lu cg=%u\n", (unsigned long)index + 1, f.display);
            task.arguments = @[@"-x", @"-D", [@(index + 1) stringValue], path];
        } else {
            task.arguments = @[@"-x", @"-o", @"-l", [@(gameWindow) stringValue], path];
        }
        NSError *error = nil;
        if (![task launchAndReturnError:&error]) {
            fprintf(stderr, "screencapture launch: %s\n", error.localizedDescription.UTF8String); return false;
        }
        [task waitUntilExit];
        if (task.terminationStatus != 0) {
            fprintf(stderr, "screencapture exit %d\n", task.terminationStatus); return false;
        }
        NSString *reference = profileDigest(gameScreen.colorSpace.ICCProfileData);
        printf("display=%u profile=%s\n", f.display, gameScreen.colorSpace.localizedName.UTF8String);
        return mac_decode(path.fileSystemRepresentation, reference.UTF8String ?: "missing", blue, wanted, out);
    }
}

bool mac_keep(const char *phase, uint32_t color) {
    @autoreleasepool {
        NSString *src = [NSString stringWithFormat:@"%s-latest.png", phase];
        NSString *dst = [NSString stringWithFormat:@"%s-%06x.png", phase, color];
        if (rename(src.fileSystemRepresentation, dst.fileSystemRepresentation) == 0) return true;
        perror("rename capture"); return false;
    }
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc == 3 && !strcmp(argv[1], "--returns")) return received_returns(argv[2], false) ? 0 : 1;
        if (argc == 5 && !strcmp(argv[1], "--sample")) return check_png(argv[2], argv[3], (uint32_t)strtoul(argv[4], NULL, 10)) ? 0 : 1;
        if (argc != 3 || (strcmp(argv[2], "0") && strcmp(argv[2], "1"))) return 2;
        gamePID = atoi(argv[1]);
        if (gamePID <= 0) return 2;
        setvbuf(stdout, NULL, _IOLBF, 0);
        bool input = CGPreflightPostEventAccess();
        bool capture = CGPreflightScreenCaptureAccess();
        printf("CGPreflightPostEventAccess=%d CGPreflightScreenCaptureAccess=%d screens=%lu\n",
            input, capture, (unsigned long)NSScreen.screens.count);
        for (NSScreen *screen in NSScreen.screens) printf("display=%u frame_points=%s scale=%.2f\n",
            [screen.deviceDescription[@"NSScreenNumber"] unsignedIntValue],
            NSStringFromRect(screen.frame).UTF8String, screen.backingScaleFactor);
        if (!capture) puts("Screen recording access unavailable; pixel observations require a permitted session.");
        NSRunningApplication *game = [NSRunningApplication runningApplicationWithProcessIdentifier:gamePID];
        if (!game) { fputs("game process unavailable for observation\n", stderr); return 1; }
        if (!game.active) printf("requested foreground activation=%d\n",
            [game activateWithOptions:NSApplicationActivateIgnoringOtherApps]);
        return observe(atoi(argv[2]), input, capture);
    }
}
