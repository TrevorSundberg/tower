// Use the existing frontmost-window selection, capture and ICC decoder in
// the same observer process. The renderer receives ordinary Cocoa events.
#define observe observe_minimize
#define received_returns minimize_drained
#include "quartz_window.m"
#include <time.h>

uint64_t mac_elapsed_ms(void) {
    return clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW) / 1000000;
}

// Foreground loss alone does not imply that the window left the screen.
int32_t mac_on_screen(void) {
    @autoreleasepool {
        NSArray *rows = CFBridgingRelease(CGWindowListCopyWindowInfo(
            kCGWindowListOptionOnScreenOnly, kCGNullWindowID));
        if (!gameWindow || !rows.count) return -1;
        for (NSDictionary *row in rows) {
            if ([row[(__bridge NSString *)kCGWindowNumber] unsignedIntValue] == gameWindow)
                return [row[(__bridge NSString *)kCGWindowOwnerPID] intValue] == gamePID ? 1 : -1;
        }
        return 0;
    }
}

bool mac_command_m(void) {
    MacFrame frame;
    if (!mac_frame(&frame)) return false;
    CGEventRef down = CGEventCreateKeyboardEvent(NULL, 46, true);
    CGEventRef up = CGEventCreateKeyboardEvent(NULL, 46, false);
    if (down && up) {
        CGEventSetFlags(down, kCGEventFlagMaskCommand);
        CGEventSetFlags(up, kCGEventFlagMaskCommand);
        CGEventPostToPid(gamePID, down);
        CGEventPostToPid(gamePID, up);
        printf("posted Command-M to focused pid=%d window=%u\n", gamePID, gameWindow);
    }
    bool posted = down && up;
    if (down) CFRelease(down);
    if (up) CFRelease(up);
    return posted;
}

// Minimizing the only window can leave its application frontmost. Switch
// to Finder first in that case, then switch back through NSWorkspace.
bool mac_activate(bool game) {
    @autoreleasepool {
        NSRunningApplication *target = game ?
            [NSRunningApplication runningApplicationWithProcessIdentifier:gamePID] :
            [NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.apple.finder"].firstObject;
        if (!target) { fputs("requested application unavailable\n", stderr); return false; }
        printf("activate %s pid=%d\n", target.bundleIdentifier.UTF8String, target.processIdentifier);
        return [target activateWithOptions:NSApplicationActivateIgnoringOtherApps];
    }
}

bool mac_game_frontmost(void) {
    CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.002, true);
    return NSWorkspace.sharedWorkspace.frontmostApplication.processIdentifier == gamePID;
}
