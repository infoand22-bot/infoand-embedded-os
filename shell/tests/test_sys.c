#define _DEFAULT_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>
#include "infoand_sys.h"

#undef NDEBUG
#include <assert.h>

static void write_file(const char * path, const char * text)
{
    FILE * file = fopen(path, "w");
    assert(file != NULL);
    fputs(text, file);
    fclose(file);
}

int main(void)
{
    char dir[] = "/tmp/infoand-sys-XXXXXX";
    assert(mkdtemp(dir) != NULL);
    assert(chdir(dir) == 0);

    assert(mkdir("zeta", 0700) == 0);
    write_file("alpha.txt", "12345");
    assert(symlink("/", "escape") == 0);

    infoand_entry_t entries[8];
    int total = 0;
    assert(infoand_list_dir(dir, entries, 8, &total) == 3 && total == 3);
    assert(strcmp(entries[0].name, "zeta") == 0 && entries[0].kind == INFOAND_ENTRY_DIR);
    assert(strcmp(entries[1].name, "alpha.txt") == 0 && entries[1].size == 5);
    assert(strcmp(entries[2].name, "escape") == 0 && entries[2].kind == INFOAND_ENTRY_OTHER);
    assert(infoand_list_dir(dir, entries, 1, &total) == 1 && total == 3);
    assert(infoand_list_dir("/nao/existe", entries, 8, &total) < 0);

    char path[64] = "/srv";
    assert(!infoand_path_enter(path, sizeof(path), ".."));
    assert(!infoand_path_enter(path, sizeof(path), "a/b"));
    assert(infoand_path_enter(path, sizeof(path), "a") && strcmp(path, "/srv/a") == 0);
    assert(infoand_path_up(path, "/srv") && strcmp(path, "/srv") == 0);
    assert(!infoand_path_up(path, "/srv"));
    char small[8] = "/srv";
    assert(!infoand_path_enter(small, sizeof(small), "longname") && strcmp(small, "/srv") == 0);

    char text[32];
    infoand_format_size(512, text, sizeof(text));
    assert(strcmp(text, "512 B") == 0);
    infoand_format_size(1536, text, sizeof(text));
    assert(strcmp(text, "1.5 KB") == 0);

    long long mem_total, mem_available;
    write_file("meminfo", "MemTotal: 1000 kB\nMemFree: 10 kB\nMemAvailable: 400 kB\n");
    assert(infoand_memory("meminfo", &mem_total, &mem_available));
    assert(mem_total == 1024000 && mem_available == 409600);
    assert(!infoand_memory("ausente", &mem_total, &mem_available));

    long seconds;
    write_file("uptime", "3725.50 100.00\n");
    assert(infoand_uptime("uptime", &seconds) && seconds == 3725);

    assert(mkdir("power", 0700) == 0 && mkdir("power/bat0", 0700) == 0);
    int percent;
    assert(!infoand_battery("power", &percent, text, sizeof(text)));
    write_file("power/bat0/type", "Battery\n");
    write_file("power/bat0/capacity", "81\n");
    write_file("power/bat0/status", "Charging\n");
    assert(infoand_battery("power", &percent, text, sizeof(text)));
    assert(percent == 81 && strcmp(text, "Charging") == 0);

    assert(mkdir("net", 0700) == 0 && mkdir("net/lo", 0700) == 0 && mkdir("net/wlan9", 0700) == 0);
    write_file("net/wlan9/operstate", "down\n");
    infoand_iface_t ifaces[4];
    assert(infoand_net_list("net", ifaces, 4) == 1);
    assert(strcmp(ifaces[0].name, "wlan9") == 0 && strcmp(ifaces[0].state, "down") == 0);
    assert(ifaces[0].ipv4[0] == '\0');

    puts("sys tests: PASS");
    return 0;
}
