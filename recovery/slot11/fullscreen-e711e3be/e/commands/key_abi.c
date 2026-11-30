#include <stddef.h>
#include <SDL3/SDL_events.h>
#define AT(field, offset) _Static_assert(offsetof(SDL_KeyboardEvent, field) == offset, #field)
_Static_assert(sizeof(SDL_Event) == 128 && _Alignof(SDL_Event) == 8, "SDL_Event");
_Static_assert(sizeof(SDL_KeyboardEvent) == 40 && _Alignof(SDL_KeyboardEvent) == 8, "SDL_KeyboardEvent");
AT(type, 0);
AT(key, 28);
AT(mod, 32);
AT(down, 36);
AT(repeat, 37);
_Static_assert(SDLK_RETURN == 13 && SDLK_KP_ENTER == 1073741912 && SDL_KMOD_ALT == 768 && SDL_EVENT_KEY_DOWN == 768, "SDL constants");
