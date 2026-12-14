/* Headless navigation test. With an argument, also saves raw RGB565 frames. */
#define _DEFAULT_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>
#include "lvgl.h"
#include "infoand_ui.h"

#define CHECK(condition) do { if(!(condition)) { \
    fprintf(stderr, "FAIL line %d: %s\n", __LINE__, #condition); exit(1); } } while(0)
#define WIDTH 1280
#define HEIGHT 800

static uint16_t frame[WIDTH * HEIGHT];
static uint16_t draw_buffer[WIDTH * HEIGHT];
static uint32_t now_ms;
static const char * frame_dir;

static uint32_t tick(void) { return now_ms; }

static void flush(lv_display_t * display, const lv_area_t * area, uint8_t * pixels)
{
    const uint16_t * source = (const uint16_t *)(const void *)pixels;
    for(int y = area->y1; y <= area->y2; y++)
        for(int x = area->x1; x <= area->x2; x++) frame[y * WIDTH + x] = *source++;
    lv_display_flush_ready(display);
}

static void run(const char * name)
{
    for(int i = 0; i < 12; i++) {
        now_ms += 40;
        (void)lv_timer_handler();
    }
    if(frame_dir == NULL || name == NULL) return;
    char path[512];
    (void)snprintf(path, sizeof(path), "%s/%s.raw", frame_dir, name);
    FILE * file = fopen(path, "wb");
    CHECK(file != NULL);
    CHECK(fwrite(frame, sizeof(frame[0]), WIDTH * HEIGHT, file) == WIDTH * HEIGHT);
    fclose(file);
}

static lv_obj_t * find(lv_obj_t * object, const char * text)
{
    if(lv_obj_has_flag(object, LV_OBJ_FLAG_HIDDEN)) return NULL;
    if(lv_obj_check_type(object, &lv_label_class) && strcmp(lv_label_get_text(object), text) == 0) return object;
    for(uint32_t i = 0; i < lv_obj_get_child_count(object); i++) {
        lv_obj_t * found = find(lv_obj_get_child(object, (int32_t)i), text);
        if(found != NULL) return found;
    }
    return NULL;
}

static bool visible(const char * text) { return find(lv_screen_active(), text) != NULL; }

static void click(const char * text)
{
    lv_obj_t * object = find(lv_screen_active(), text);
    CHECK(object != NULL);
    while(object != NULL && !lv_obj_has_flag(object, LV_OBJ_FLAG_CLICKABLE)) object = lv_obj_get_parent(object);
    CHECK(object != NULL);
    (void)lv_obj_send_event(object, LV_EVENT_CLICKED, NULL);
    run(NULL);
}

int main(int argc, char ** argv)
{
    if(argc > 1) frame_dir = argv[1];

    char root[] = "/tmp/infoand-ui-XXXXXX";
    CHECK(mkdtemp(root) != NULL);
    char path[256];
    (void)snprintf(path, sizeof(path), "%s/Documentos", root);
    CHECK(mkdir(path, 0700) == 0);
    (void)snprintf(path, sizeof(path), "%s/Documentos/relatório.txt", root);
    FILE * file = fopen(path, "w");
    CHECK(file != NULL);
    fputs("ok", file);
    fclose(file);
    for(int i = 0; i < 150; i++) {
        (void)snprintf(path, sizeof(path), "%s/arquivo-%03d.log", root, i);
        file = fopen(path, "w");
        CHECK(file != NULL);
        fclose(file);
    }
    CHECK(setenv("INFOAND_FILES_ROOT", root, 1) == 0);

    lv_init();
    lv_tick_set_cb(tick);
    lv_display_t * display = lv_display_create(WIDTH, HEIGHT);
    lv_display_set_buffers(display, draw_buffer, NULL, sizeof(draw_buffer), LV_DISPLAY_RENDER_MODE_PARTIAL);
    lv_display_set_flush_cb(display, flush);
    infoand_ui_create();
    run("painel");
    CHECK(!visible("Voltar"));

    click("Consulta do armazenamento local.");
    run("arquivos");
    CHECK(visible(root) && visible("Documentos") && visible("Mostrando 100 de 151 itens."));
    CHECK(!visible("Pasta acima"));
    click("Documentos");
    CHECK(visible("relatório.txt") && visible("2 B") && visible("Pasta acima"));
    click("Pasta acima");
    CHECK(visible(root));

    click("Rede");
    run("rede");
    CHECK(visible("Wi-Fi BCM4330"));
    click("Configurações");
    run("configuracoes");
    CHECK(visible("Memória") && visible("Bateria"));

    click("Voltar");
    CHECK(visible("Wi-Fi BCM4330"));
    click("Voltar");
    CHECK(visible("Documentos"));
    click("Voltar");
    CHECK(visible("InfoAND Browser") && !visible("Voltar"));

    click("Andy");
    CHECK(visible("Andy remoto"));
    click("Browser");

    /* Repeated navigation must not exhaust LVGL memory or the history. */
    for(int i = 0; i < 200; i++) {
        click("Arquivos");
        click("Painel");
    }
    for(int i = 0; i < 16; i++) click("Voltar");
    CHECK(!visible("Voltar"));

    puts("ui tests: PASS");
    return 0;
}
