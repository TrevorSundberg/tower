#include <stdio.h>
#include <SDL_video.h>
bool mac_inventory_mode(const char *label, SDL_DisplayID display, const SDL_DisplayMode *mode) {
    if (!mode || mode->displayID != display) {
        fprintf(stderr, "missing %s timing for SDL display %u\n", label, display);
        return false;
    }
    printf("%s %d %d %d %d\n", label, mode->w, mode->h,
           mode->refresh_rate_numerator, mode->refresh_rate_denominator);
    return true;
}
