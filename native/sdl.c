// SDL transport only. The game owns the framebuffer, sound mixing and input policy.
#define SDL_MAIN_HANDLED
#include <SDL.h>
#include <stdint.h>
#include <stdio.h>

static SDL_Window *window;
static SDL_Renderer *renderer;
static SDL_Texture *screen;
static SDL_AudioDeviceID device;
static int pitch;

void kd_close(void) {
    SDL_SetRelativeMouseMode(SDL_FALSE);
    if (device) SDL_CloseAudioDevice(device);
    if (screen) SDL_DestroyTexture(screen);
    if (renderer) SDL_DestroyRenderer(renderer);
    if (window) SDL_DestroyWindow(window);
    SDL_Quit();
}

int64_t kd_open(int64_t w, int64_t h, int64_t hidden) {
    SDL_SetMainReady();
    SDL_SetHint(SDL_HINT_RENDER_SCALE_QUALITY, "0");
    if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_TIMER) != 0) goto fail;
    SDL_Rect bounds = {0, 0, 1280, 800};
    SDL_GetDisplayUsableBounds(0, &bounds);
    int scale = bounds.w >= 3*w && bounds.h >= 3*h + 50 ? 3 : 2;
    window = SDL_CreateWindow("DUSK RELAY   /   KONTUR",
        SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED, w*scale, h*scale,
        SDL_WINDOW_RESIZABLE | SDL_WINDOW_ALLOW_HIGHDPI | (hidden ? SDL_WINDOW_HIDDEN : 0));
    if (!window) goto fail;
    SDL_SetWindowMinimumSize(window, w, h);
    renderer = SDL_CreateRenderer(window, -1, SDL_RENDERER_ACCELERATED | SDL_RENDERER_PRESENTVSYNC);
    if (!renderer) renderer = SDL_CreateRenderer(window, -1, SDL_RENDERER_SOFTWARE);
    if (!renderer || SDL_RenderSetLogicalSize(renderer, w, h) < 0) goto fail;
    screen = SDL_CreateTexture(renderer, SDL_PIXELFORMAT_RGB888, SDL_TEXTUREACCESS_STREAMING, w, h);
    if (!screen) goto fail;
    pitch = w * 4;
    return 1;
fail:
    fprintf(stderr, "SDL video: %s\n", SDL_GetError());
    kd_close();
    return 0;
}

void kd_present(uint32_t *pixels) {
    SDL_UpdateTexture(screen, NULL, pixels, pitch);
    SDL_RenderClear(renderer);
    SDL_RenderCopy(renderer, screen, NULL, NULL);
    SDL_RenderPresent(renderer);
}

void kd_capture(int64_t active) {
    SDL_SetRelativeMouseMode(active ? SDL_TRUE : SDL_FALSE);
    SDL_ShowCursor(active ? SDL_DISABLE : SDL_ENABLE);
    SDL_GetRelativeMouseState(NULL, NULL);
}

void kd_fullscreen(void) {
    const int full = SDL_GetWindowFlags(window) & SDL_WINDOW_FULLSCREEN;
    SDL_SetWindowFullscreen(window, full ? 0 : SDL_WINDOW_FULLSCREEN_DESKTOP);
}

// Signed scancodes for down/up, mouse buttons start at 512, system events at 1024.
int64_t kd_event(void) {
    SDL_Event e;
    while (SDL_PollEvent(&e)) {
        switch (e.type) {
        case SDL_QUIT: return 1024;
        case SDL_WINDOWEVENT:
            if (e.window.event == SDL_WINDOWEVENT_FOCUS_LOST) return 1025;
            if (e.window.event == SDL_WINDOWEVENT_CLOSE) return 1024;
            break;
        case SDL_KEYDOWN: case SDL_KEYUP:
            if (e.key.repeat || e.key.keysym.scancode == 0) break;
            return (e.type == SDL_KEYDOWN ? 1 : -1) * (int)e.key.keysym.scancode;
        case SDL_MOUSEBUTTONDOWN: case SDL_MOUSEBUTTONUP:
            return (e.type == SDL_MOUSEBUTTONDOWN ? 1 : -1) * (512 + e.button.button);
        case SDL_MOUSEWHEEL:
            if (e.wheel.y) return 1026;
            break;
        }
    }
    return 0;
}

int64_t kd_mouse(void) {
    int x, y;
    SDL_GetRelativeMouseState(&x, &y);
    return (int64_t)x * 65536 + (uint16_t)y;
}

int64_t kd_clock(void) {
    Uint64 n = SDL_GetPerformanceCounter(), f = SDL_GetPerformanceFrequency();
    return (int64_t)((n / f) * 1000000 + (n % f) * 1000000 / f);
}

void kd_sleep(int64_t ms) { SDL_Delay((Uint32)ms); }

int64_t kd_audio(int64_t hz) {
    if (SDL_InitSubSystem(SDL_INIT_AUDIO) != 0) return 0;
    SDL_AudioSpec want = {0};
    want.freq = (int)hz;
    want.format = AUDIO_S16SYS;
    want.channels = 2;
    want.samples = 512;
    device = SDL_OpenAudioDevice(NULL, 0, &want, NULL, 0);
    if (!device) return 0;
    SDL_PauseAudioDevice(device, 0);
    return 1;
}

int64_t kd_queued(void) { return device ? SDL_GetQueuedAudioSize(device) / 4 : 0; }
void kd_queue(int16_t *samples, int64_t frames) {
    if (device) SDL_QueueAudio(device, samples, (Uint32)(frames * 4));
}
