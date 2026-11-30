// API boundary for the session's display configuration and the existing PNG observer.
#define main transition_main
#define observe observe_sealed_exclusive
#include "quartz_window.m"
#undef main
#import <CoreVideo/CoreVideo.h>
#import <SDL3/SDL_video.h>

typedef struct { uint32_t w, h, n, d; } Timing;
extern bool exclusive_plan(Timing *);
extern bool exclusive_pixels(Timing *, bool);
static Timing request;

static NSArray *offers(CGDirectDisplayID display) {
    NSDictionary *options = @{(__bridge NSString *)kCGDisplayShowDuplicateLowResolutionModes: @YES};
    return CFBridgingRelease(CGDisplayCopyAllDisplayModes(display, (__bridge CFDictionaryRef)options));
}

static NSDictionary *modeInfo(CGDisplayModeRef mode) {
    return @{@"id": @(CGDisplayModeGetIODisplayModeID(mode)), @"flags": @(CGDisplayModeGetIOFlags(mode)),
             @"w": @(CGDisplayModeGetWidth(mode)), @"h": @(CGDisplayModeGetHeight(mode)),
             @"pw": @(CGDisplayModeGetPixelWidth(mode)), @"ph": @(CGDisplayModeGetPixelHeight(mode)),
             @"hz": @(CGDisplayModeGetRefreshRate(mode))};
}

static double activeHz(CGDirectDisplayID display, CGDisplayModeRef active) {
    double hz = CGDisplayModeGetRefreshRate(active);
    if (hz == 0) {
        CVDisplayLinkRef link;
        if (CVDisplayLinkCreateWithCGDisplay(display, &link) == kCVReturnSuccess) {
            CVTime period = CVDisplayLinkGetNominalOutputVideoRefreshPeriod(link);
            if (!(period.flags & kCVTimeIsIndefinite) && period.timeValue > 0)
                hz = (double)period.timeScale / period.timeValue;
            printf("CoreVideo_nominal_period=%lld/%d flags=%d nominal_Hz=%.12g\n",
                   (long long)period.timeValue, period.timeScale, period.flags, hz);
            CVDisplayLinkRelease(link);
        }
    }
    return hz;
}

static NSDictionary *snapshot(CGDirectDisplayID display) {
    CGDisplayModeRef mode = CGDisplayCopyDisplayMode(display);
    if (!mode) return nil;
    CFUUIDRef uuid = CGDisplayCreateUUIDFromDisplayID(display);
    NSString *identity = uuid ? CFBridgingRelease(CFUUIDCreateString(NULL, uuid)) : nil;
    if (uuid) CFRelease(uuid);
    CGRect bounds = CGDisplayBounds(display);
    NSDictionary *row = identity ? @{@"display": @(display), @"uuid": identity, @"mode": modeInfo(mode),
        @"x": @(bounds.origin.x), @"y": @(bounds.origin.y),
        @"activeHz": @(activeHz(display, mode)), @"bw": @(bounds.size.width), @"bh": @(bounds.size.height)} : nil;
    CGDisplayModeRelease(mode);
    return row;
}

static void recordMode(const char *label, CGDirectDisplayID display, CGDisplayModeRef mode) {
    printf("%s display=%u mode_id=%d points=%zux%zu pixels=%zux%zu CG_Hz=%.12g flags=0x%x gui=%d\n",
           label, display, CGDisplayModeGetIODisplayModeID(mode), CGDisplayModeGetWidth(mode),
           CGDisplayModeGetHeight(mode), CGDisplayModeGetPixelWidth(mode), CGDisplayModeGetPixelHeight(mode),
           CGDisplayModeGetRefreshRate(mode), CGDisplayModeGetIOFlags(mode), CGDisplayModeIsUsableForDesktopGUI(mode));
}

void mac_sdl_mode(const char *label, uint32_t primary, const SDL_DisplayMode *mode) {
    printf("%s primary=%u display=%u %dx%d %d/%d Hz density=%.6g float_Hz=%.9g format=0x%x\n",
           label, primary, mode->displayID, mode->w, mode->h, mode->refresh_rate_numerator,
           mode->refresh_rate_denominator, mode->pixel_density, mode->refresh_rate, mode->format);
}

#ifdef TOWER_DISPLAY_INVENTORY
extern bool exclusive_inventory(void);

bool mac_inventory_mode(const char *label, SDL_DisplayID display, const SDL_DisplayMode *mode) {
    if (!mode || mode->displayID != display) {
        fprintf(stderr, "missing %s timing for SDL display %u\n", label, display);
        return false;
    }
    printf("%s %d %d %d %d\n", label, mode->w, mode->h,
           mode->refresh_rate_numerator, mode->refresh_rate_denominator);
    return true;
}
#endif

static bool activeTiming(CGDirectDisplayID display, const Timing *t, uint32_t windowDisplay, int32_t pw, int32_t ph) {
    CGDisplayModeRef active = CGDisplayCopyDisplayMode(display);
    if (!active) return false;
    recordMode("cg_current", display, active);
    double hz = activeHz(display, active);
    bool ok = (!windowDisplay || (windowDisplay == display && pw > 0 && ph > 0 &&
        (size_t)pw == CGDisplayModeGetPixelWidth(active) && (size_t)ph == CGDisplayModeGetPixelHeight(active)))
        && t->w == CGDisplayModeGetWidth(active)
        && t->h == CGDisplayModeGetHeight(active) && t->d && hz > 0 && fabs(hz - (double)t->n/t->d) < 0.0005;
    CGDisplayModeRelease(active);
    printf("system_timing_matches=%d window_display=%u\n", ok, windowDisplay);
    return ok;
}

bool mac_active_timing(const Timing *t, uint32_t windowDisplay, int32_t pw, int32_t ph) {
    return activeTiming(CGMainDisplayID(), t, windowDisplay, pw, ph);
}

// Cleanup uses the saved display identity and all recorded mode properties.
// A repaired mode is reported separately and the qualification remains failed.
static bool repair(NSDictionary *saved, NSDictionary *now) {
    if (!now || ![saved[@"display"] isEqual:now[@"display"]] || ![saved[@"uuid"] isEqual:now[@"uuid"]]) return false;
    CGDirectDisplayID display = [saved[@"display"] unsignedIntValue];
    for (id entry in offers(display)) {
        CGDisplayModeRef mode = (__bridge CGDisplayModeRef)entry;
        if (![saved[@"mode"] isEqual:modeInfo(mode)]) continue;
        CGDisplayConfigRef config;
        CGError result = CGBeginDisplayConfiguration(&config);
        if (result == kCGErrorSuccess) {
            result = CGConfigureDisplayWithDisplayMode(config, display, mode, NULL);
            if (result == kCGErrorSuccess) result = CGCompleteDisplayConfiguration(config, kCGConfigureForSession);
            else CGCancelDisplayConfiguration(config);
        }
        printf("session_repair_result=%d\n", result);
        if (result == kCGErrorSuccess && [saved isEqual:snapshot(display)]) return true;
    }
    return false;
}

#ifdef TOWER_DISPLAY_INVENTORY
extern bool monitor_plan(void);
extern bool monitor_pixels(const Timing *, uint32_t, int32_t, bool);
static CGDirectDisplayID expectedScreen;
static int32_t monitorMode;

uint32_t mac_screen_for_display(SDL_DisplayID id) {
    SDL_Rect bounds;
    if (!SDL_GetDisplayBounds(id, &bounds)) {
        fprintf(stderr, "SDL_GetDisplayBounds(%u): %s\n", id, SDL_GetError());
        return 0;
    }
    CGRect rect = CGRectMake(bounds.x, bounds.y, bounds.w, bounds.h);
    CGDirectDisplayID found = 0;
    for (NSScreen *screen in NSScreen.screens) {
        CGDirectDisplayID number = [screen.deviceDescription[@"NSScreenNumber"] unsignedIntValue];
        if (!CGRectEqualToRect(CGDisplayBounds(number), rect)) continue;
        if (CGDisplayIsInMirrorSet(number)) { fputs("mirrored screen cannot establish independent placement\n", stderr); return 0; }
        if (found) { fputs("ambiguous mirrored display bounds\n", stderr); return 0; }
        found = number;
        printf("screen sdl=%u cg=%u bounds=%s scale=%.3f name=%s\n", id, number,
               NSStringFromRect(rect).UTF8String, screen.backingScaleFactor, screen.localizedName.UTF8String);
    }
    if (!found) fprintf(stderr, "no NSScreen for SDL display %u bounds %s\n", id, NSStringFromRect(rect).UTF8String);
    return found;
}

bool mac_monitor_timing(const Timing *t, uint32_t expected, const MacFrame *frame, int32_t w, int32_t h) {
    if (!expected || frame->display != expected) {
        fprintf(stderr, "window on CG display %u, expected %u\n", frame->display, expected);
        return false;
    }
    // A decorated window occupies only part of its screen. phase() checks
    // its drawable against the measured client area and title inset.
    return activeTiming(expected, t, captureDisplay ? frame->display : 0, w, h);
}

static NSDictionary *desktopState(void) {
    NSMutableDictionary *rows = [NSMutableDictionary dictionary];
    for (NSScreen *screen in NSScreen.screens) {
        CGDirectDisplayID display = [screen.deviceDescription[@"NSScreenNumber"] unsignedIntValue];
        NSDictionary *row = snapshot(display);
        if (!row) return nil;
        rows[row[@"uuid"]] = row;
    }
    return rows.count ? rows : nil;
}
#endif

int32_t observe_sealed_exclusive(int32_t unused, bool input, bool capture) {
#ifdef TOWER_DISPLAY_INVENTORY
    if (expectedScreen) return monitor_pixels(&request, expectedScreen, monitorMode, capture) ? 0 : 1;
#endif
    return exclusive_pixels(&request, capture) ? 0 : 1;
}

int main(int argc, char **argv) {
    @autoreleasepool {
#ifdef TOWER_DISPLAY_INVENTORY
        if (argc == 2 && !strcmp(argv[1], "--monitor-plan")) return monitor_plan() ? 0 : 1;
        if (argc == 3 && !strcmp(argv[1], "--save-desktop"))
            return [desktopState() writeToFile:@(argv[2]) atomically:YES] ? 0 : 1;
        if (argc == 3 && (!strcmp(argv[1], "--check-desktop") || !strcmp(argv[1], "--repair-desktop"))) {
            NSDictionary *saved = [NSDictionary dictionaryWithContentsOfFile:@(argv[2])];
            NSDictionary *now = desktopState();
            printf("desktop=%s\n", now.description.UTF8String ?: "missing");
            if (saved && [saved isEqual:now]) { puts("original desktops confirmed"); return 0; }
            if (!strcmp(argv[1], "--repair-desktop")) {
                for (NSString *uuid in saved) {
                    if (![saved[uuid] isEqual:now[uuid]])
                        printf("display=%s repair_verified=%d\n", uuid.UTF8String, repair(saved[uuid], now[uuid]));
                }
            }
            fputs("desktop configuration differs from the original\n", stderr);
            return 1;
        }
        if (argc == 9 && !strcmp(argv[1], "--monitor-live")) {
            expectedScreen = (uint32_t)strtoul(argv[3], NULL, 10);
            monitorMode = atoi(argv[4]);
            request = (Timing){atoi(argv[5]), atoi(argv[6]), atoi(argv[7]), atoi(argv[8])};
            captureDisplay = monitorMode != 0; // Fullscreen cases capture the entire display.
            additionalWindowLayer = kCGMainMenuWindowLevel + 1;
            char *live[] = {argv[0], argv[2], "0", NULL};
            return transition_main(3, live);
        }
        if (argc == 2 && !strcmp(argv[1], "--inventory")) return exclusive_inventory() ? 0 : 1;
#endif
        if (argc == 3 && !strcmp(argv[1], "--plan")) {
            NSDictionary *saved = snapshot(CGMainDisplayID());
            if (!saved || ![saved writeToFile:@(argv[2]) atomically:YES]) {
                fputs("cannot record the original CoreGraphics desktop snapshot\n", stderr); return 1;
            }
            CGDirectDisplayID display = CGMainDisplayID();
            NSArray *rows = offers(display);
            if (!rows.count) { puts("no CoreGraphics modes"); return 1; }
            for (id entry in rows) recordMode("cg_offer", display, (__bridge CGDisplayModeRef)entry);
            if (!exclusive_plan(&request)) return 1;
            printf("request=%u %u %u %u\n", request.w, request.h, request.n, request.d);
            return 0;
        }
        if (argc == 3 && !strcmp(argv[1], "--changed")) {
            NSDictionary *saved = [NSDictionary dictionaryWithContentsOfFile:@(argv[2])];
            NSDictionary *now = snapshot(CGMainDisplayID());
            printf("exclusive=%s\n", now.description.UTF8String ?: "missing");
            if (!saved || !now || ![saved[@"uuid"] isEqual:now[@"uuid"]] ||
                ![saved[@"display"] isEqual:now[@"display"]]) return 1;
            NSDictionary *before = saved[@"mode"], *after = now[@"mode"];
            bool changed = ![before[@"w"] isEqual:after[@"w"]] || ![before[@"h"] isEqual:after[@"h"]] ||
                ![saved[@"activeHz"] isEqual:now[@"activeHz"]];
            printf("system_timing_changed=%d\n", changed);
            return changed ? 0 : 1;
        }
        if (argc == 3 && (!strcmp(argv[1], "--check") || !strcmp(argv[1], "--repair"))) {
            NSDictionary *saved = [NSDictionary dictionaryWithContentsOfFile:@(argv[2])];
            NSDictionary *now = snapshot(CGMainDisplayID());
            printf("current=%s\n", now.description.UTF8String ?: "missing");
            if (saved && [saved isEqual:now]) { puts("original desktop confirmed"); return 0; }
            if (!strcmp(argv[1], "--repair")) printf("repair_verified=%d\n", repair(saved, now));
            fputs("original desktop did not return\n", stderr);
            return 1;
        }
        if (argc == 7 && !strcmp(argv[1], "--live")) {
            request = (Timing){atoi(argv[3]), atoi(argv[4]), atoi(argv[5]), atoi(argv[6])};
            additionalWindowLayer = kCGMainMenuWindowLevel + 1;
            char *live[] = {argv[0], argv[2], "0", NULL};
            return transition_main(3, live);
        }
        if (argc == 5 && !strcmp(argv[1], "--sample")) return transition_main(argc, argv);
        return 2;
    }
}
