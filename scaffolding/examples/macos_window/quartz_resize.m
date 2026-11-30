// Drive the top-left resize handle in global Quartz points on the test desktop.
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#include <stdbool.h>
#include <unistd.h>

bool mac_drag_corner_by(CGWindowID window, int dx, int dy) {
    NSArray *rows = CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionIncludingWindow, window));
    CGRect frame;
    if (rows.count != 1 || !CGRectMakeWithDictionaryRepresentation(
            (__bridge CFDictionaryRef)rows[0][(__bridge NSString *)kCGWindowBounds], &frame)) return false;
    CGPoint start = CGPointMake(CGRectGetMinX(frame) + 1, CGRectGetMinY(frame) + 1);
    struct { CGEventType type; CGFloat dx, dy; } drag[] = {
        { kCGEventMouseMoved, 0, 0 }, { kCGEventLeftMouseDown, 0, 0 },
        { kCGEventLeftMouseDragged, dx / 10, dy / 10 }, { kCGEventLeftMouseDragged, dx, dy },
        { kCGEventLeftMouseUp, dx, dy }
    };
    CGEventRef events[sizeof(drag)/sizeof(drag[0])];
    size_t count = sizeof(events)/sizeof(events[0]);
    for (size_t i = 0; i < count; ++i) {
        CGPoint p = CGPointMake(start.x + drag[i].dx, start.y + drag[i].dy);
        events[i] = CGEventCreateMouseEvent(NULL, drag[i].type, p, kCGMouseButtonLeft);
        if (!events[i]) {
            while (i) CFRelease(events[--i]);
            return false;
        }
    }
    for (size_t i = 0; i < count; ++i) {
        CGEventPost(kCGHIDEventTap, events[i]);
        CFRelease(events[i]);
        usleep(100000);
    }
    return true;
}

bool mac_drag_corner(CGWindowID window) {
    return mac_drag_corner_by(window, 81, 57);
}
