#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include "lvgl.h"
#include "infoand_ui.h"

#if defined(INFOAND_DESKTOP)
#include <SDL.h>
#include "src/drivers/sdl/lv_sdl_window.h"
#include "src/drivers/sdl/lv_sdl_mouse.h"
#include "src/drivers/sdl/lv_sdl_keyboard.h"
#elif defined(INFOAND_FBDEV)
#include <dirent.h>
#include <fcntl.h>
#include <linux/input.h>
#include <sys/ioctl.h>
#include <unistd.h>
#include "src/drivers/display/fb/lv_linux_fbdev.h"
#include "src/drivers/evdev/lv_evdev.h"

#define INFOAND_BITS_PER_LONG (sizeof(unsigned long) * 8U)
#define INFOAND_NBITS(n) (((n) + INFOAND_BITS_PER_LONG) / INFOAND_BITS_PER_LONG)
#define INFOAND_TEST_BIT(bit, array) \
    (((array)[(bit) / INFOAND_BITS_PER_LONG] >> ((bit) % INFOAND_BITS_PER_LONG)) & 1UL)

static bool is_absolute_touch_device(const char * path)
{
    int fd = open(path, O_RDONLY | O_CLOEXEC | O_NONBLOCK);
    if(fd < 0) return false;

    unsigned long evbits[INFOAND_NBITS(EV_MAX + 1)] = {0};
    unsigned long absbits[INFOAND_NBITS(ABS_MAX + 1)] = {0};
    unsigned long keybits[INFOAND_NBITS(KEY_MAX + 1)] = {0};

    bool valid =
        ioctl(fd, EVIOCGBIT(0, sizeof(evbits)), evbits) >= 0 &&
        ioctl(fd, EVIOCGBIT(EV_ABS, sizeof(absbits)), absbits) >= 0 &&
        ioctl(fd, EVIOCGBIT(EV_KEY, sizeof(keybits)), keybits) >= 0 &&
        INFOAND_TEST_BIT(EV_ABS, evbits) &&
        INFOAND_TEST_BIT(EV_KEY, evbits) &&
        INFOAND_TEST_BIT(ABS_X, absbits) &&
        INFOAND_TEST_BIT(ABS_Y, absbits) &&
        INFOAND_TEST_BIT(BTN_TOUCH, keybits);

    close(fd);
    return valid;
}

static const char * find_touch_device(void)
{
    const char * configured = getenv("INFOAND_TOUCH_DEVICE");
    if(configured != NULL && configured[0] != '\0') return configured;

    static char path[64];
    for(unsigned i = 0; i < 32; i++) {
        (void)snprintf(path, sizeof(path), "/dev/input/event%u", i);
        if(is_absolute_touch_device(path)) return path;
    }
    return NULL;
}

static void initialize_touch(lv_display_t * display)
{
    const char * path = find_touch_device();
    if(path == NULL) {
        fputs("InfoAND: touchscreen not found (requires ABS_X/ABS_Y and BTN_TOUCH)\n", stderr);
        return;
    }

    lv_indev_t * touch = lv_evdev_create(LV_INDEV_TYPE_POINTER, path);
    if(touch == NULL) {
        fprintf(stderr, "InfoAND: cannot open touchscreen %s\n", path);
        return;
    }
    lv_indev_set_display(touch, display);
    fprintf(stderr, "InfoAND: touchscreen input attached: %s\n", path);
}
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
    const char * fbdev_path = getenv("INFOAND_FBDEV_DEVICE");
    if(fbdev_path == NULL || fbdev_path[0] == '\0') fbdev_path = "/dev/fb0";
    if(access(fbdev_path, W_OK) != 0) {
        perror("InfoAND: framebuffer device unavailable");
        return 1;
    }
    lv_linux_fbdev_set_file(display, fbdev_path);
    initialize_touch(display);
#else
#error "No display backend selected"
#endif

    infoand_ui_create();

    for(;;) {
        uint32_t wait_ms = lv_timer_handler();
#if defined(INFOAND_FBDEV)
        if(wait_ms < 1) wait_ms = 1;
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
