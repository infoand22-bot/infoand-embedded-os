#define _DEFAULT_SOURCE
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/utsname.h>
#include <time.h>
#include "lvgl.h"
#include "infoand_sys.h"
#include "infoand_ui.h"

LV_FONT_DECLARE(infoand_font_14)
LV_FONT_DECLARE(infoand_font_16)
LV_FONT_DECLARE(infoand_font_20)
LV_FONT_DECLARE(infoand_font_24)

#define C_NAVY       0x142235
#define C_NAVY2      0x1B3048
#define C_PANEL      0x20364E
#define C_CYAN       0x28C5D8
#define C_LIME       0xB6ED67
#define C_ORANGE     0xFF9F43
#define C_TEXT       0xF4F7FB
#define C_MUTED      0xAAB8C8
#define C_LINE       0x34485E

static lv_obj_t * content;
static lv_obj_t * page_title;
static lv_obj_t * page_subtitle;
static lv_obj_t * page_body;
static lv_obj_t * nav_buttons[6];
static const char * page_names[] = {"Painel", "Browser", "Andy", "Arquivos", "Rede", "Configurações"};
static const char * page_subtitles[] = {
    "Seu espaço de trabalho",
    "Navegador InfoAND",
    "Assistente remoto InfoAND",
    "Arquivos deste dispositivo (somente leitura)",
    "Conectividade do dispositivo",
    "Informações do sistema"
};

#define PAGE_COUNT 6
#define HISTORY_MAX 16
#define FILES_SHOWN 100

enum { PAGE_HOME, PAGE_BROWSER, PAGE_ANDY, PAGE_FILES, PAGE_NETWORK, PAGE_SETTINGS };

static lv_obj_t * back_button;
static lv_obj_t * clock_label;
static unsigned current_page;
static unsigned history[HISTORY_MAX];
static unsigned history_length;
static char files_root[INFOAND_PATH_MAX];
static char files_path[INFOAND_PATH_MAX];
static infoand_entry_t entries[FILES_SHOWN];

static void show_page(unsigned page);
static void navigate(unsigned page);

static const char * env_or(const char * name, const char * fallback)
{
    const char * value = getenv(name);
    return (value != NULL && value[0] != '\0') ? value : fallback;
}

static lv_color_t color(uint32_t hex) { return lv_color_hex(hex); }

static lv_obj_t * label(lv_obj_t * parent, const char * value, uint32_t hex, const lv_font_t * font)
{
    lv_obj_t * item = lv_label_create(parent);
    lv_label_set_text(item, value);
    lv_obj_set_style_text_color(item, color(hex), 0);
    lv_obj_set_style_text_font(item, font, 0);
    return item;
}

static lv_obj_t * panel(lv_obj_t * parent)
{
    lv_obj_t * box = lv_obj_create(parent);
    lv_obj_remove_flag(box, LV_OBJ_FLAG_SCROLLABLE);
    lv_obj_set_width(box, LV_PCT(100));
    lv_obj_set_height(box, LV_SIZE_CONTENT);
    lv_obj_set_style_bg_color(box, color(C_NAVY2), 0);
    lv_obj_set_style_border_color(box, color(C_LINE), 0);
    lv_obj_set_style_border_width(box, 1, 0);
    lv_obj_set_style_radius(box, 14, 0);
    lv_obj_set_style_pad_all(box, 20, 0);
    lv_obj_set_style_pad_row(box, 12, 0);
    lv_obj_set_flex_flow(box, LV_FLEX_FLOW_COLUMN);
    return box;
}

static void clear_body(void)
{
    /* The old body may own the object whose event is running: delete later. */
    if(page_body) {
        lv_obj_add_flag(page_body, LV_OBJ_FLAG_HIDDEN);
        lv_obj_delete_async(page_body);
    }
    page_body = lv_obj_create(content);
    lv_obj_remove_flag(page_body, LV_OBJ_FLAG_SCROLLABLE);
    lv_obj_set_width(page_body, LV_PCT(100));
    lv_obj_set_height(page_body, LV_SIZE_CONTENT);
    lv_obj_set_style_bg_opa(page_body, LV_OPA_TRANSP, 0);
    lv_obj_set_style_border_width(page_body, 0, 0);
    lv_obj_set_style_pad_all(page_body, 0, 0);
    lv_obj_set_style_pad_row(page_body, 16, 0);
    lv_obj_set_flex_flow(page_body, LV_FLEX_FLOW_COLUMN);
}

static lv_obj_t * add_card(const char * title, const char * description, const char * state)
{
    lv_obj_t * card = panel(page_body);
    label(card, title, C_TEXT, &infoand_font_20);
    label(card, description, C_MUTED, &infoand_font_14);
    if(state != NULL) label(card, state, C_ORANGE, &infoand_font_14);
    return card;
}

static void open_page_event(lv_event_t * event)
{
    navigate((unsigned)(uintptr_t)lv_event_get_user_data(event));
}

static void add_shortcut(unsigned page, const char * title, const char * description, const char * state)
{
    lv_obj_t * card = add_card(title, description, state);
    lv_obj_add_flag(card, LV_OBJ_FLAG_CLICKABLE);
    lv_obj_set_style_border_color(card, color(C_CYAN), LV_STATE_PRESSED);
    lv_obj_add_event_cb(card, open_page_event, LV_EVENT_CLICKED, (void *)(uintptr_t)page);
}

static lv_obj_t * action_button(lv_obj_t * parent, const char * text, lv_event_cb_t callback)
{
    lv_obj_t * button = lv_button_create(parent);
    lv_obj_set_height(button, 48);
    lv_obj_set_style_bg_color(button, color(C_PANEL), 0);
    lv_obj_add_event_cb(button, callback, LV_EVENT_CLICKED, NULL);
    lv_obj_t * caption = label(button, text, C_TEXT, &infoand_font_16);
    lv_obj_center(caption);
    return button;
}

static void refresh_event(lv_event_t * event)
{
    (void)event;
    show_page(current_page);
}

static void folder_up_event(lv_event_t * event)
{
    (void)event;
    if(infoand_path_up(files_path, files_root)) show_page(PAGE_FILES);
}

static void folder_open_event(lv_event_t * event)
{
    unsigned index = (unsigned)(uintptr_t)lv_event_get_user_data(event);
    if(infoand_path_enter(files_path, sizeof(files_path), entries[index].name)) show_page(PAGE_FILES);
}

static void show_files(void)
{
    lv_obj_t * bar = lv_obj_create(page_body);
    lv_obj_remove_flag(bar, LV_OBJ_FLAG_SCROLLABLE);
    lv_obj_set_size(bar, LV_PCT(100), LV_SIZE_CONTENT);
    lv_obj_set_style_bg_opa(bar, LV_OPA_TRANSP, 0);
    lv_obj_set_style_border_width(bar, 0, 0);
    lv_obj_set_style_pad_all(bar, 0, 0);
    lv_obj_set_flex_flow(bar, LV_FLEX_FLOW_ROW);
    if(strcmp(files_path, files_root) != 0) action_button(bar, "Pasta acima", folder_up_event);
    action_button(bar, "Atualizar", refresh_event);

    lv_obj_t * where = label(page_body, files_path, C_CYAN, &infoand_font_14);
    lv_obj_set_width(where, LV_PCT(100));

    int total = 0;
    int count = infoand_list_dir(files_path, entries, FILES_SHOWN, &total);
    if(count < 0) {
        add_card("Não foi possível abrir a pasta", strerror(-count), NULL);
        return;
    }
    if(count == 0) add_card("Pasta vazia", "Nenhum arquivo nesta pasta.", NULL);

    for(int i = 0; i < count; i++) {
        const infoand_entry_t * entry = &entries[i];
        lv_obj_t * row = lv_button_create(page_body);
        lv_obj_set_size(row, LV_PCT(100), 52);
        lv_obj_set_style_bg_color(row, color(C_NAVY2), 0);
        lv_obj_set_flex_flow(row, LV_FLEX_FLOW_ROW);
        lv_obj_set_flex_align(row, LV_FLEX_ALIGN_START, LV_FLEX_ALIGN_CENTER, LV_FLEX_ALIGN_CENTER);
        lv_obj_t * name = label(row, entry->name, C_TEXT, &infoand_font_16);
        lv_label_set_long_mode(name, LV_LABEL_LONG_DOT);
        lv_obj_set_height(name, lv_font_get_line_height(&infoand_font_16));
        lv_obj_set_flex_grow(name, 1);
        char detail[32];
        if(entry->kind == INFOAND_ENTRY_DIR) {
            (void)snprintf(detail, sizeof(detail), "Pasta");
            lv_obj_add_event_cb(row, folder_open_event, LV_EVENT_CLICKED, (void *)(uintptr_t)i);
        }
        else {
            if(entry->kind == INFOAND_ENTRY_FILE) infoand_format_size(entry->size, detail, sizeof(detail));
            else (void)snprintf(detail, sizeof(detail), "Atalho ou especial");
            lv_obj_remove_flag(row, LV_OBJ_FLAG_CLICKABLE);
        }
        label(row, detail, entry->kind == INFOAND_ENTRY_DIR ? C_CYAN : C_MUTED, &infoand_font_14);
    }

    if(total > count) {
        char notice[64];
        (void)snprintf(notice, sizeof(notice), "Mostrando %d de %d itens.", count, total);
        label(page_body, notice, C_ORANGE, &infoand_font_14);
    }
    label(page_body, "Somente leitura: abrir, copiar e excluir ainda não estão disponíveis.",
          C_MUTED, &infoand_font_14);
}

static const char * link_state(const char * state)
{
    if(strcmp(state, "up") == 0) return "Ativa";
    if(strcmp(state, "down") == 0) return "Desativada";
    if(strcmp(state, "dormant") == 0) return "Em espera";
    return "Estado desconhecido";
}

static void show_network(void)
{
    action_button(page_body, "Atualizar", refresh_event);

    infoand_iface_t ifaces[8];
    char sysfs_net[INFOAND_PATH_MAX];
    (void)snprintf(sysfs_net, sizeof(sysfs_net), "%s/class/net", env_or("INFOAND_SYSFS", "/sys"));
    int count = infoand_net_list(sysfs_net, ifaces, 8);
    if(count <= 0) add_card("Nenhuma interface de rede", "O kernel não informou interfaces além da local.", NULL);
    for(int i = 0; i < count; i++) {
        char detail[128];
        (void)snprintf(detail, sizeof(detail), "%s · IPv4: %s", link_state(ifaces[i].state),
                       ifaces[i].ipv4[0] ? ifaces[i].ipv4 : "sem endereço");
        add_card(ifaces[i].name, detail, NULL);
    }
    add_card("Wi-Fi BCM4330", "Escolha e conexão de redes sem fio.",
             "Ainda não disponível: driver, firmware e NVRAM não validados");
}

static void show_settings(void)
{
    char text[192], first[32], second[32];
    const char * procfs = env_or("INFOAND_PROCFS", "/proc");
    char path[INFOAND_PATH_MAX];
    long long total, available;

    struct utsname system_name;
    if(uname(&system_name) == 0) {
        (void)snprintf(text, sizeof(text), "%.40s %.60s · %.40s",
                       system_name.sysname, system_name.release, system_name.machine);
        add_card("Sistema", text, NULL);
    }

    (void)snprintf(path, sizeof(path), "%s/meminfo", procfs);
    if(infoand_memory(path, &total, &available)) {
        infoand_format_size(available, first, sizeof(first));
        infoand_format_size(total, second, sizeof(second));
        (void)snprintf(text, sizeof(text), "%s livres de %s", first, second);
    }
    else (void)snprintf(text, sizeof(text), "Não informada pelo kernel");
    add_card("Memória", text, NULL);

    if(infoand_storage(files_root, &total, &available)) {
        infoand_format_size(available, first, sizeof(first));
        infoand_format_size(total, second, sizeof(second));
        (void)snprintf(text, sizeof(text), "%s livres de %s", first, second);
    }
    else (void)snprintf(text, sizeof(text), "Não informado pelo kernel");
    add_card("Armazenamento", text, NULL);

    long seconds;
    (void)snprintf(path, sizeof(path), "%s/uptime", procfs);
    if(infoand_uptime(path, &seconds)) {
        (void)snprintf(text, sizeof(text), "%ld h %02ld min", seconds / 3600, (seconds / 60) % 60);
        add_card("Tempo ligado", text, NULL);
    }

    int percent;
    char status[24];
    (void)snprintf(path, sizeof(path), "%s/class/power_supply", env_or("INFOAND_SYSFS", "/sys"));
    if(infoand_battery(path, &percent, status, sizeof(status))) {
        const char * state = strcmp(status, "Charging") == 0 ? "carregando"
                             : strcmp(status, "Full") == 0 ? "carregada"
                             : strcmp(status, "Discharging") == 0 ? "em uso" : "estado desconhecido";
        (void)snprintf(text, sizeof(text), "%d%% · %s", percent, state);
    }
    else (void)snprintf(text, sizeof(text), "Não informada pelo kernel");
    add_card("Bateria", text, NULL);

    add_card("Tela, som e energia", "Brilho, volume e suspensão.",
             "Ainda não disponível: drivers do P5 pendentes");
    action_button(page_body, "Atualizar", refresh_event);
}

static void show_page(unsigned page)
{
    if(page >= PAGE_COUNT) return;
    bool same_page = page == current_page;
    current_page = page;
    lv_label_set_text(page_title, page_names[page]);
    lv_label_set_text(page_subtitle, page_subtitles[page]);
    for(unsigned i = 0; i < PAGE_COUNT; i++) {
        lv_obj_set_style_bg_color(nav_buttons[i], color(i == page ? C_NAVY2 : C_NAVY), 0);
        lv_obj_set_style_border_color(nav_buttons[i], color(i == page ? C_CYAN : C_NAVY), 0);
    }
    if(history_length > 0) lv_obj_remove_flag(back_button, LV_OBJ_FLAG_HIDDEN);
    else lv_obj_add_flag(back_button, LV_OBJ_FLAG_HIDDEN);
    clear_body();
    if(!same_page || page == PAGE_FILES) lv_obj_scroll_to_y(content, 0, LV_ANIM_OFF);

    if(page == PAGE_HOME) {
        add_shortcut(PAGE_BROWSER, "InfoAND Browser", "Navegação web integrada ao sistema.",
                     "Integração Linux ARM32 ainda não validada");
        add_shortcut(PAGE_ANDY, "Andy", "Assistente executado no servidor InfoAND.",
                     "Aguardando integração segura da API");
        add_shortcut(PAGE_FILES, "Arquivos", "Consulta do armazenamento local.", NULL);
        add_shortcut(PAGE_NETWORK, "Rede", "Interfaces de rede e endereços.", NULL);
        add_shortcut(PAGE_SETTINGS, "Configurações", "Memória, armazenamento e bateria.", NULL);
    }
    else if(page == PAGE_BROWSER) {
        add_card("InfoAND Browser", "O navegador Android existente não é tratado como binário Linux.",
                 "Motor Linux ARM32 e integração pendentes");
    }
    else if(page == PAGE_ANDY) {
        add_card("Andy remoto", "O processamento de IA permanece no servidor infoand-vnic.",
                 "HTTPS, autenticação e streaming ainda não integrados");
    }
    else if(page == PAGE_FILES) show_files();
    else if(page == PAGE_NETWORK) show_network();
    else show_settings();
}

static void navigate(unsigned page)
{
    if(page == current_page) {
        show_page(page);
        return;
    }
    if(history_length == HISTORY_MAX) {
        memmove(history, history + 1, (HISTORY_MAX - 1) * sizeof(history[0]));
        history_length--;
    }
    history[history_length++] = current_page;
    show_page(page);
}

static void back_event(lv_event_t * event)
{
    (void)event;
    if(history_length == 0) return;
    show_page(history[--history_length]);
}

static void nav_event(lv_event_t * event)
{
    navigate((unsigned)(uintptr_t)lv_event_get_user_data(event));
}

static void update_clock(lv_timer_t * timer)
{
    (void)timer;
    time_t now = time(NULL);
    struct tm local;
    char text[32];
    if(localtime_r(&now, &local) == NULL || strftime(text, sizeof(text), "%d/%m/%Y  %H:%M", &local) == 0) return;
    if(strcmp(lv_label_get_text(clock_label), text) != 0) lv_label_set_text(clock_label, text);
}

static void create_nav_button(lv_obj_t * parent, unsigned page)
{
    lv_obj_t * button = lv_button_create(parent);
    nav_buttons[page] = button;
    lv_obj_set_width(button, LV_PCT(100));
    lv_obj_set_height(button, 58);
    lv_obj_set_style_radius(button, 10, 0);
    lv_obj_set_style_bg_color(button, color(page == 0 ? C_NAVY2 : C_NAVY), 0);
    lv_obj_set_style_border_color(button, color(page == 0 ? C_CYAN : C_NAVY), 0);
    lv_obj_set_style_border_width(button, 1, 0);
    lv_obj_add_event_cb(button, nav_event, LV_EVENT_CLICKED, (void *)(uintptr_t)page);
    lv_obj_t * text = lv_label_create(button);
    lv_label_set_text(text, page_names[page]);
    lv_obj_center(text);
}

void infoand_ui_create(void)
{
    lv_obj_t * screen = lv_screen_active();
    lv_obj_set_style_bg_color(screen, color(C_NAVY), 0);
    lv_obj_set_style_text_color(screen, color(C_TEXT), 0);
    lv_obj_set_style_text_font(screen, &infoand_font_16, 0);

    const char * home = env_or("HOME", "/root");
    (void)snprintf(files_root, sizeof(files_root), "%s", env_or("INFOAND_FILES_ROOT", home));
    (void)snprintf(files_path, sizeof(files_path), "%s", files_root);
    current_page = PAGE_HOME;
    history_length = 0;
    page_body = NULL;

    lv_obj_t * root = lv_obj_create(screen);
    lv_obj_remove_flag(root, LV_OBJ_FLAG_SCROLLABLE);
    lv_obj_set_size(root, LV_PCT(100), LV_PCT(100));
    lv_obj_set_style_bg_color(root, color(C_NAVY), 0);
    lv_obj_set_style_border_width(root, 0, 0);
    lv_obj_set_style_pad_all(root, 0, 0);
    lv_obj_set_flex_flow(root, LV_FLEX_FLOW_COLUMN);
    lv_obj_set_style_pad_row(root, 0, 0);

    lv_obj_t * header = lv_obj_create(root);
    lv_obj_set_width(header, LV_PCT(100));
    lv_obj_set_height(header, 66);
    lv_obj_set_style_bg_color(header, color(0x101C2B), 0);
    lv_obj_set_style_border_color(header, color(C_LINE), 0);
    lv_obj_set_style_radius(header, 0, 0);
    lv_obj_set_style_pad_hor(header, 24, 0);
    lv_obj_set_flex_flow(header, LV_FLEX_FLOW_ROW);
    lv_obj_set_flex_align(header, LV_FLEX_ALIGN_SPACE_BETWEEN, LV_FLEX_ALIGN_CENTER, LV_FLEX_ALIGN_CENTER);
    lv_obj_remove_flag(header, LV_OBJ_FLAG_SCROLLABLE);
    lv_obj_set_style_pad_ver(header, 0, 0);
    lv_obj_set_style_pad_column(header, 20, 0);
    label(header, "InfoAND", C_CYAN, &infoand_font_24);
    back_button = action_button(header, "Voltar", back_event);
    lv_obj_t * spacer = lv_obj_create(header);
    lv_obj_set_size(spacer, 1, 1);
    lv_obj_set_flex_grow(spacer, 1);
    lv_obj_set_style_opa(spacer, LV_OPA_TRANSP, 0);
    clock_label = label(header, "", C_MUTED, &infoand_font_16);
    update_clock(NULL);
    (void)lv_timer_create(update_clock, 1000, NULL);

    lv_obj_t * main = lv_obj_create(root);
    lv_obj_remove_flag(main, LV_OBJ_FLAG_SCROLLABLE);
    lv_obj_set_width(main, LV_PCT(100));
    lv_obj_set_flex_grow(main, 1);
    lv_obj_set_style_bg_opa(main, LV_OPA_TRANSP, 0);
    lv_obj_set_style_border_width(main, 0, 0);
    lv_obj_set_style_pad_all(main, 0, 0);
    lv_obj_set_flex_flow(main, LV_FLEX_FLOW_ROW);
    lv_obj_set_style_pad_column(main, 0, 0);

    lv_obj_t * sidebar = lv_obj_create(main);
    lv_obj_set_width(sidebar, 220);
    lv_obj_set_height(sidebar, LV_PCT(100));
    lv_obj_set_style_bg_color(sidebar, color(0x17283B), 0);
    lv_obj_set_style_border_color(sidebar, color(C_LINE), 0);
    lv_obj_set_style_radius(sidebar, 0, 0);
    lv_obj_set_style_pad_all(sidebar, 12, 0);
    lv_obj_set_style_pad_row(sidebar, 9, 0);
    lv_obj_set_flex_flow(sidebar, LV_FLEX_FLOW_COLUMN);
    for(unsigned i = 0; i < PAGE_COUNT; i++) create_nav_button(sidebar, i);

    content = lv_obj_create(main);
    lv_obj_set_flex_grow(content, 1);
    lv_obj_set_height(content, LV_PCT(100));
    lv_obj_set_style_bg_opa(content, LV_OPA_TRANSP, 0);
    lv_obj_set_style_border_width(content, 0, 0);
    lv_obj_set_style_pad_all(content, 28, 0);
    lv_obj_set_style_pad_row(content, 10, 0);
    lv_obj_set_flex_flow(content, LV_FLEX_FLOW_COLUMN);
    page_title = lv_label_create(content);
    lv_label_set_text(page_title, "Painel");
    lv_obj_set_style_text_color(page_title, color(C_TEXT), 0);
    lv_obj_set_style_text_font(page_title, &infoand_font_24, 0);
    page_subtitle = lv_label_create(content);
    lv_label_set_text(page_subtitle, "Seu espaço de trabalho");
    lv_obj_set_style_text_color(page_subtitle, color(C_MUTED), 0);
    lv_obj_set_style_text_font(page_subtitle, &infoand_font_16, 0);

    show_page(PAGE_HOME);

    lv_obj_t * footer = lv_obj_create(root);
    lv_obj_set_width(footer, LV_PCT(100));
    lv_obj_set_height(footer, 36);
    lv_obj_set_style_bg_color(footer, color(C_NAVY), 0);
    lv_obj_set_style_border_color(footer, color(C_LINE), 0);
    lv_obj_set_style_radius(footer, 0, 0);
    lv_obj_set_style_pad_hor(footer, 18, 0);
    lv_obj_set_style_pad_ver(footer, 0, 0);
    lv_obj_remove_flag(footer, LV_OBJ_FLAG_SCROLLABLE);
    lv_obj_set_flex_flow(footer, LV_FLEX_FLOW_ROW);
    lv_obj_set_flex_align(footer, LV_FLEX_ALIGN_SPACE_BETWEEN, LV_FLEX_ALIGN_CENTER, LV_FLEX_ALIGN_CENTER);
    label(footer, "InfoAND Embedded OS · Shell 0.2 · em desenvolvimento", C_MUTED, &infoand_font_14);
    label(footer, "Andy — seu parceiro de ideias e soluções da InfoAND.", C_TEXT, &infoand_font_14);
}
