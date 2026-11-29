// macOS API boundary for the Tower observer. No code loads into the game.
#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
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
typedef struct { int32_t mode, w, h, changes, pulses; bool presented; } GameFrame;
typedef struct { int32_t w, h; uint32_t left, right; } Samples;

extern int32_t observe(int32_t floating, bool input, bool capture);
static pid_t gamePID;
static CGWindowID gameWindow;
static CGFloat backingScale;

bool mac_frame(MacFrame *out) {
    @autoreleasepool {
        // AppKit refreshes time-varying application state on main run-loop turns.
        CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.001, true);
        if (NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier != gamePID) return false;
        NSArray *windows = CFBridgingRelease(CGWindowListCopyWindowInfo(
            kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements, kCGNullWindowID));
        for (NSDictionary *win in windows) {
            if ([win[(__bridge NSString *)kCGWindowOwnerPID] intValue] != gamePID ||
                [win[(__bridge NSString *)kCGWindowLayer] intValue] != 0 || [win[(__bridge NSString *)kCGWindowAlpha] doubleValue] <= 0) continue;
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
                if (!gameWindow) printf("PID %d window %u display %u (%s) backingScaleFactor %.3f\n",
                    gamePID, wid, display, screen.localizedName.UTF8String, s);
                gameWindow = wid; backingScale = s;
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

bool mac_key(uint32_t code, bool down, bool option, bool repeated) {
    CGEventRef e = CGEventCreateKeyboardEvent(NULL, (CGKeyCode)code, down);
    if (!e) { fputs("CGEventCreateKeyboardEvent failed\n", stderr); return false; }
    // Cocoa sends modifier changes through flagsChanged. SDL tracks that
    // state separately from the Return event's modifierFlags.
    if (code == 58) CGEventSetType(e, kCGEventFlagsChanged);
    CGEventSetFlags(e, option ? kCGEventFlagMaskAlternate : 0);
    CGEventSetIntegerValueField(e, kCGKeyboardEventAutorepeat, repeated);
    CGEventPostToPid(gamePID, e);
    CFRelease(e);
    printf("posted to pid=%d key=%u down=%d option=%d repeat=%d\n", gamePID, code, down, option, repeated);
    return true;
}

static uint32_t pixel(NSBitmapImageRep *image, NSInteger x, NSInteger y) {
    NSColor *c = [[image colorAtX:x y:y] colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
    return lround(c.redComponent*255) | (lround(c.greenComponent*255) << 8) | (lround(c.blueComponent*255) << 16);
}

bool mac_capture(const char *phase, Samples *out) {
    @autoreleasepool {
        NSString *path = [NSString stringWithFormat:@"%s-latest.png", phase];
        MacFrame f;
        if (!mac_frame(&f)) { fputs("game window lost foreground or display association during capture\n", stderr); return false; }
        NSTask *task = [NSTask new];
        task.executableURL = [NSURL fileURLWithPath:@"/usr/sbin/screencapture"];
        task.arguments = @[@"-x", @"-o", @"-l", [@(gameWindow) stringValue], path];
        NSError *error = nil;
        if (![task launchAndReturnError:&error]) {
            fprintf(stderr, "screencapture launch: %s\n", error.localizedDescription.UTF8String); return false;
        }
        [task waitUntilExit];
        if (task.terminationStatus != 0) {
            fprintf(stderr, "screencapture exit %d\n", task.terminationStatus); return false;
        }
        NSBitmapImageRep *im = [NSBitmapImageRep imageRepWithContentsOfFile:path];
        if (![im isKindOfClass:NSBitmapImageRep.class] || im.pixelsWide < 8 || im.pixelsHigh < 8) {
            fputs("could not decode captured PNG\n", stderr); return false;
        }
        NSInteger y = im.pixelsHigh / 2;
        *out = (Samples){(int32_t)im.pixelsWide, (int32_t)im.pixelsHigh,
            pixel(im, im.pixelsWide/8, y), pixel(im, im.pixelsWide*7/8, y)};
        printf("%s capture=%dx%d source=%s samples_sRGB_packed=%06x,%06x\n", phase, out->w, out->h,
            im.colorSpace.localizedName.UTF8String, out->left, out->right);
        return true;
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
