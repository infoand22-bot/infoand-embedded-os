#include <stdio.h>
#include <dirent.h>
#include <time.h>
#include <sys/statvfs.h>
#include <string.h>
#include "lvgl.h"
#include "infoand_ui.h"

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
static lv_obj_t * system_status_label;
static lv_obj_t * network_status_label;
static lv_obj_t * clock_label;
static const char * page_names[] = {"Painel", "Browser", "Andy", "Arquivos", "Rede", "Configurações"};
static const char * page_subtitles[] = {
    "Seu espaço de trabalho",
    "Navegador InfoAND",
    "Assistente remoto InfoAND",
    "Arquivos deste dispositivo",
    "Conectividade do P5",
    "Preferências do sistema"
};

static lv_color_t color(uint32_t hex) { return lv_color_hex(hex); }

static void label(lv_obj_t * parent, const char * value, uint32_t hex, const lv_font_t * font)
{
    lv_obj_t * item = lv_label_create(parent);
    lv_label_set_text(item, value);
    lv_obj_set_style_text_color(item, color(hex), 0);
    lv_obj_set_style_text_font(item, font, 0);
}

static lv_obj_t * panel(lv_obj_t * parent)
{
    lv_obj_t * box = lv_obj_create(parent);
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
    system_status_label = NULL;
    network_status_label = NULL;
    if(page_body) lv_obj_delete(page_body);
    page_body = lv_obj_create(content);
    lv_obj_set_width(page_body, LV_PCT(100));
    lv_obj_set_height(page_body, LV_SIZE_CONTENT);
    lv_obj_set_style_bg_opa(page_body, LV_OPA_TRANSP, 0);
    lv_obj_set_style_border_width(page_body, 0, 0);
    lv_obj_set_style_pad_all(page_body, 0, 0);
    lv_obj_set_style_pad_row(page_body, 16, 0);
    lv_obj_set_flex_flow(page_body, LV_FLEX_FLOW_COLUMN);
}

static void add_card(const char * title, const char * description, const char * state)
{
    lv_obj_t * card = panel(page_body);
    label(card, title, C_TEXT, &lv_font_montserrat_20);
    label(card, description, C_MUTED, &lv_font_montserrat_14);
    label(card, state, C_ORANGE, &lv_font_montserrat_14);
}

static void update_clock(lv_timer_t * timer)
{
    (void)timer;
    if(clock_label == NULL) return;
    time_t now = time(NULL);
    struct tm * local = gmtime(&now);
    char value[32] = "--:--";
    if(local != NULL) (void)strftime(value, sizeof(value), "%a  %H:%M UTC", local);
    lv_label_set_text(clock_label, value);
}

static const char * network_state(void)
{
    DIR * directory = opendir("/sys/class/net");
    if(directory == NULL) return "indisponível";
    struct dirent * entry;
    static char result[32];
    int active = 0;
    while((entry = readdir(directory)) != NULL) {
        if(entry->d_name[0] == '.' || strcmp(entry->d_name, "lo") == 0) continue;
        char path[512], state[16] = {0};
        (void)snprintf(path, sizeof(path), "/sys/class/net/%s/operstate", entry->d_name);
        FILE * file = fopen(path, "r");
        if(file == NULL) continue;
        if(fgets(state, sizeof(state), file) != NULL && strncmp(state, "up", 2) == 0) active++;
        fclose(file);
    }
    closedir(directory);
    (void)snprintf(result, sizeof(result), "%s", active ? "interface ativa" : "sem link ativo");
    return result;
}

static void refresh_system_status(lv_timer_t * timer)
{
    (void)timer;
    if(system_status_label == NULL && network_status_label == NULL) return;

    char line[160], memory_text[80], storage_text[80], status[400];
    unsigned long total_kb = 0, available_kb = 0;
    double uptime_seconds = 0.0;
    unsigned battery = 0;
    FILE * file = fopen("/proc/meminfo", "r");
    if(file != NULL) {
        while(fgets(line, sizeof(line), file) != NULL) {
            unsigned long value = 0;
            if(sscanf(line, "MemTotal: %lu kB", &value) == 1) total_kb = value;
            else if(sscanf(line, "MemAvailable: %lu kB", &value) == 1) available_kb = value;
            if(total_kb && available_kb) break;
        }
        fclose(file);
    }
    file = fopen("/proc/uptime", "r");
    if(file != NULL) {
        if(fscanf(file, "%lf", &uptime_seconds) != 1) uptime_seconds = 0.0;
        fclose(file);
    }
    if(total_kb && available_kb)
        (void)snprintf(memory_text, sizeof(memory_text), "%lu / %lu MB livres/total", available_kb / 1024UL, total_kb / 1024UL);
    else
        (void)snprintf(memory_text, sizeof(memory_text), "indisponível");

    struct statvfs fs;
    if(statvfs("/", &fs) == 0 && fs.f_frsize != 0) {
        unsigned long long total_mb = ((unsigned long long)fs.f_blocks * fs.f_frsize) / (1024ULL * 1024ULL);
        unsigned long long free_mb = ((unsigned long long)fs.f_bavail * fs.f_frsize) / (1024ULL * 1024ULL);
        (void)snprintf(storage_text, sizeof(storage_text), "%llu / %llu MB livres/total", free_mb, total_mb);
    }
    else {
        (void)snprintf(storage_text, sizeof(storage_text), "indisponível");
    }

    const char * net = network_state();
    if(network_status_label != NULL) lv_label_set_text(network_status_label, net);
    unsigned long hours = (unsigned long)(uptime_seconds / 3600.0);
    unsigned long minutes = ((unsigned long)(uptime_seconds / 60.0)) % 60UL;
    file = fopen("/sys/class/power_supply/battery/capacity", "r");
    if(file != NULL && fscanf(file, "%u", &battery) == 1) {
        (void)snprintf(status, sizeof(status), "Memória: %s\nArmazenamento: %s\nLigado há: %lu h %lu min\nBateria: %u%%\nRede: %s", memory_text, storage_text, hours, minutes, battery, net);
    }
    else {
        (void)snprintf(status, sizeof(status), "Memória: %s\nArmazenamento: %s\nLigado há: %lu h %lu min\nBateria: não detectada\nRede: %s", memory_text, storage_text, hours, minutes, net);
    }
    if(file != NULL) fclose(file);
    if(system_status_label != NULL) lv_label_set_text(system_status_label, status);
}

static void show_page(unsigned page)
{
    if(page > 5) return;
    lv_label_set_text(page_title, page_names[page]);
    lv_label_set_text(page_subtitle, page_subtitles[page]);
    for(unsigned i = 0; i < 6; i++) {
        lv_obj_set_style_bg_color(nav_buttons[i], color(i == page ? C_NAVY2 : C_NAVY), 0);
        lv_obj_set_style_border_color(nav_buttons[i], color(i == page ? C_CYAN : C_NAVY), 0);
    }
    clear_body();

    if(page == 0) {
        lv_obj_t * live_card = panel(page_body);
        label(live_card, "Estado do dispositivo", C_TEXT, &lv_font_montserrat_20);
        system_status_label = lv_label_create(live_card);
        lv_obj_set_style_text_color(system_status_label, color(C_CYAN), 0);
        lv_obj_set_style_text_font(system_status_label, &lv_font_montserrat_16, 0);
        refresh_system_status(NULL);
        add_card("InfoAND Browser", "Navegação web integrada ao sistema.", "Integração Linux ARM32 ainda não validada");
        add_card("Andy", "Assistente executado no servidor InfoAND.", "Aguardando integração segura da API");
        add_card("Arquivos", "Gerenciamento do armazenamento local.", "Backend de arquivos pendente");
        add_card("Rede", "Wi-Fi, conexão e serviços.", "BCM4330: driver, firmware e NVRAM pendentes");
        add_card("Sistema P5", "Tela 1280×800 · Tegra 2 · ARMv7-A.", "Portabilidade de hardware em andamento");
    }
    else if(page == 1) {
        add_card("InfoAND Browser", "O navegador Android existente não é tratado como binário Linux.", "Motor Linux ARM32 e integração pendentes");
    }
    else if(page == 2) {
        add_card("Andy remoto", "O processamento de IA permanece no servidor infoand-vnic.", "HTTPS, autenticação e streaming ainda não integrados");
    }
    else if(page == 3) {
        add_card("Armazenamento", "Arquivos e diretórios serão exibidos após integração do backend.", "Nenhuma operação de disco simulada");
    }
    else if(page == 4) {
        lv_obj_t * link_card = panel(page_body);
        label(link_card, "Estado das interfaces", C_TEXT, &lv_font_montserrat_20);
        network_status_label = lv_label_create(link_card);
        lv_obj_set_style_text_color(network_status_label, color(C_CYAN), 0);
        lv_obj_set_style_text_font(network_status_label, &lv_font_montserrat_16, 0);
        refresh_system_status(NULL);
        add_card("Wi-Fi BCM4330", "Conectividade do tablet P5.", "Driver, firmware e NVRAM ainda não validados");
        add_card("Rede segura", "DHCP, DNS e TLS.", "Serviços ainda não conectados");
    }
    else {
        add_card("Tela e toque", "Resolução-alvo 1280×800; controles dimensionados para toque.", "Drivers LCD, CMC623 e touchscreen pendentes");
        add_card("Energia e áudio", "Suspensão, bateria, volume e áudio.", "Hardware ainda não integrado");
        add_card("Acessibilidade", "Contraste alto e navegação com foco visível.", "Preferências persistentes serão adicionadas");
    }
}

static void nav_event(lv_event_t * event)
{
    unsigned page = (unsigned)(uintptr_t)lv_event_get_user_data(event);
    show_page(page);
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

    lv_obj_t * root = lv_obj_create(screen);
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
    label(header, "InfoAND", C_CYAN, &lv_font_montserrat_24);
    label(header, "P5  ·  ARM32  ·  Sistema em desenvolvimento", C_MUTED, &lv_font_montserrat_14);
    clock_label = lv_label_create(header);
    lv_obj_set_style_text_color(clock_label, color(C_LIME), 0);
    lv_obj_set_style_text_font(clock_label, &lv_font_montserrat_16, 0);
    update_clock(NULL);

    lv_obj_t * main = lv_obj_create(root);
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
    for(unsigned i = 0; i < 6; i++) create_nav_button(sidebar, i);

    content = lv_obj_create(main);
    lv_obj_set_flex_grow(content, 1);
    lv_obj_set_height(content, LV_PCT(100));
    lv_obj_set_style_bg_opa(content, LV_OPA_TRANSP, 0);
    lv_obj_set_style_border_width(content, 0, 0);
    lv_obj_set_style_pad_all(content, 28, 0);
    lv_obj_set_style_pad_row(content, 10, 0);
    lv_obj_set_flex_flow(content, LV_FLEX_FLOW_COLUMN);
    lv_obj_set_scroll_dir(content, LV_DIR_VER);
    lv_obj_set_scrollbar_mode(content, LV_SCROLLBAR_MODE_AUTO);
    page_title = lv_label_create(content);
    lv_label_set_text(page_title, "Painel");
    lv_obj_set_style_text_color(page_title, color(C_TEXT), 0);
    lv_obj_set_style_text_font(page_title, &lv_font_montserrat_24, 0);
    page_subtitle = lv_label_create(content);
    lv_label_set_text(page_subtitle, "Seu espaço de trabalho");
    lv_obj_set_style_text_color(page_subtitle, color(C_MUTED), 0);
    lv_obj_set_style_text_font(page_subtitle, &lv_font_montserrat_16, 0);

    page_body = NULL;
    show_page(0);
    (void)lv_timer_create(refresh_system_status, 5000, NULL);
    (void)lv_timer_create(update_clock, 1000, NULL);

    lv_obj_t * footer = lv_obj_create(root);
    lv_obj_set_width(footer, LV_PCT(100));
    lv_obj_set_height(footer, 36);
    lv_obj_set_style_bg_color(footer, color(C_NAVY), 0);
    lv_obj_set_style_border_color(footer, color(C_LINE), 0);
    lv_obj_set_style_radius(footer, 0, 0);
    lv_obj_set_style_pad_hor(footer, 18, 0);
    lv_obj_set_flex_flow(footer, LV_FLEX_FLOW_ROW);
    lv_obj_set_flex_align(footer, LV_FLEX_ALIGN_SPACE_BETWEEN, LV_FLEX_ALIGN_CENTER, LV_FLEX_ALIGN_CENTER);
    label(footer, "InfoAND Embedded OS · Shell nativo 0.1", C_MUTED, &lv_font_montserrat_14);
    label(footer, "Andy — seu parceiro de ideias e soluções da InfoAND.", C_TEXT, &lv_font_montserrat_14);
}
