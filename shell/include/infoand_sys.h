/* Read-only system queries used by the shell. No LVGL dependency. */
#ifndef INFOAND_SYS_H
#define INFOAND_SYS_H

#include <stdbool.h>
#include <stddef.h>

#define INFOAND_NAME_MAX 256
#define INFOAND_PATH_MAX 1024

typedef enum { INFOAND_ENTRY_DIR, INFOAND_ENTRY_FILE, INFOAND_ENTRY_OTHER } infoand_entry_kind_t;

typedef struct {
    char name[INFOAND_NAME_MAX];
    infoand_entry_kind_t kind;
    long long size;
} infoand_entry_t;

typedef struct {
    char name[32];
    char state[16];
    char ipv4[64];
} infoand_iface_t;

/* Lists a directory, folders first. Symlinks are reported as OTHER and never
 * followed. Returns the number of entries written (<= max) or -errno. */
int infoand_list_dir(const char * path, infoand_entry_t * out, int max, int * total);
bool infoand_path_enter(char * path, size_t cap, const char * name);
/* Moves to the parent folder, never above root. */
bool infoand_path_up(char * path, const char * root);
void infoand_format_size(long long bytes, char * out, size_t cap);

/* sysfs_net is normally /sys/class/net. Returns the count or -errno. */
int infoand_net_list(const char * sysfs_net, infoand_iface_t * out, int max);

/* Each returns false when the kernel does not provide the information. */
bool infoand_memory(const char * meminfo_path, long long * total, long long * available);
bool infoand_uptime(const char * uptime_path, long * seconds);
bool infoand_storage(const char * path, long long * total, long long * available);
bool infoand_battery(const char * sysfs_power, int * percent, char * status, size_t cap);

#endif
