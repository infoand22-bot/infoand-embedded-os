#ifndef INFOAND_LV_CONF_H
#define INFOAND_LV_CONF_H
#define LV_CONF_H

#define LV_COLOR_DEPTH 16
#define LV_USE_OS LV_OS_NONE
/* The 64 KB default is too small for a folder listing. */
#define LV_MEM_SIZE (2U * 1024U * 1024U)
#define LV_USE_DRAW_SW 1
#define LV_USE_LOG 0
#define LV_USE_DEMO_WIDGETS 0
#define LV_USE_DEMO_BENCHMARK 0
#define LV_USE_DEMO_STRESS 0
#define LV_USE_SDL 1
#define LV_USE_LINUX_FBDEV 1
#define LV_USE_EVDEV 0
#define LV_USE_FREETYPE 0
#define LV_USE_FONT_COMPRESSED 0
#define LV_FONT_MONTSERRAT_14 1
#define LV_FONT_MONTSERRAT_16 1
#define LV_FONT_MONTSERRAT_20 1
#define LV_FONT_MONTSERRAT_24 1
#define LV_FONT_DEFAULT &lv_font_montserrat_16

#endif
