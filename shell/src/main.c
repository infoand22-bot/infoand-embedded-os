#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <time.h>
#include "lvgl.h"
#if defined(INFOAND_DESKTOP)
#include <SDL.h>
#endif
#include "infoand_ui.h"

#if defined(INFOAND_DESKTOP)
#include "src/drivers/sdl/lv_sdl_window.h"
#include "src/drivers/sdl/lv_sdl_mouse.h"
#include "src/drivers/sdl/lv_sdl_keyboard.h"
#elif defined(INFOAND_FBDEV)
#include "src/drivers/display/fb/lv_linux_fbdev.h"
#endif

int main(void)
{
    lv_init();

#if defined(INFOAND_DESKTOP)
    lv_display_t * display = lv_sdl_window_create(1280, 800);
    if(display == NULL) {
        fputs("InfoAND: SDL display initialization failed\n", stderr);
        return 1;
    }
    lv_sdl_window_set_title(display, "InfoAND Embedded OS — Simulator");
    (void)lv_sdl_mouse_create();
    (void)lv_sdl_keyboard_create();
#elif defined(INFOAND_FBDEV)
    lv_display_t * display = lv_linux_fbdev_create();
    if(display == NULL) {
        fputs("InfoAND: framebuffer initialization failed\n", stderr);
        return 1;
    }
#else
#error "No display backend selected"
#endif

    infoand_ui_create();

    for(;;) {
        uint32_t wait_ms = lv_timer_handler();
#if defined(INFOAND_FBDEV)
        if(wait_ms > 20) wait_ms = 20;
        struct timespec delay = {.tv_sec = 0, .tv_nsec = (long)wait_ms * 1000000L};
        (void)nanosleep(&delay, NULL);
#else
        (void)wait_ms;
        SDL_Delay(5);
#endif
    }
    return 0;
}
