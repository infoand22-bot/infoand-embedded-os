#define _DEFAULT_SOURCE
#include <arpa/inet.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <ifaddrs.h>
#include <netinet/in.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/statvfs.h>
#include "infoand_sys.h"

static int compare_entries(const void * a, const void * b)
{
    const infoand_entry_t * left = a;
    const infoand_entry_t * right = b;
    bool left_dir = left->kind == INFOAND_ENTRY_DIR;
    bool right_dir = right->kind == INFOAND_ENTRY_DIR;
    if(left_dir != right_dir) return left_dir ? -1 : 1;
    int order = strcasecmp(left->name, right->name);
    return order ? order : strcmp(left->name, right->name);
}

int infoand_list_dir(const char * path, infoand_entry_t * out, int max, int * total)
{
    DIR * dir = opendir(path);
    if(dir == NULL) return -errno;

    infoand_entry_t * all = NULL;
    size_t count = 0, cap = 0;
    struct dirent * item;
    while((item = readdir(dir)) != NULL) {
        if(strcmp(item->d_name, ".") == 0 || strcmp(item->d_name, "..") == 0) continue;
        if(count == cap) {
            cap = cap ? cap * 2 : 64;
            infoand_entry_t * grown = realloc(all, cap * sizeof(*all));
            if(grown == NULL) {
                free(all);
                closedir(dir);
                return -ENOMEM;
            }
            all = grown;
        }
        infoand_entry_t * entry = &all[count];
        struct stat info;
        if(fstatat(dirfd(dir), item->d_name, &info, AT_SYMLINK_NOFOLLOW) != 0) continue;
        (void)snprintf(entry->name, sizeof(entry->name), "%s", item->d_name);
        entry->kind = S_ISDIR(info.st_mode) ? INFOAND_ENTRY_DIR
                      : S_ISREG(info.st_mode) ? INFOAND_ENTRY_FILE : INFOAND_ENTRY_OTHER;
        entry->size = (long long)info.st_size;
        count++;
    }
    closedir(dir);

    if(count > 1) qsort(all, count, sizeof(*all), compare_entries);
    int written = count < (size_t)max ? (int)count : max;
    if(written > 0) memcpy(out, all, (size_t)written * sizeof(*all));
    if(total != NULL) *total = (int)count;
    free(all);
    return written;
}

bool infoand_path_enter(char * path, size_t cap, const char * name)
{
    if(name[0] == '\0' || strchr(name, '/') != NULL ||
       strcmp(name, ".") == 0 || strcmp(name, "..") == 0) return false;
    size_t length = strlen(path);
    const char * separator = (length > 0 && path[length - 1] == '/') ? "" : "/";
    if(length + strlen(separator) + strlen(name) >= cap) return false;
    (void)snprintf(path + length, cap - length, "%s%s", separator, name);
    return true;
}

bool infoand_path_up(char * path, const char * root)
{
    if(strcmp(path, root) == 0) return false;
    char * slash = strrchr(path, '/');
    if(slash == NULL) return false;
    if(slash == path) slash[1] = '\0';
    else *slash = '\0';
    if(strlen(path) < strlen(root)) (void)strcpy(path, root);
    return true;
}

void infoand_format_size(long long bytes, char * out, size_t cap)
{
    static const char * units[] = {"B", "KB", "MB", "GB", "TB"};
    double value = (double)bytes;
    unsigned unit = 0;
    while(value >= 1024.0 && unit < 4) {
        value /= 1024.0;
        unit++;
    }
    if(unit == 0) (void)snprintf(out, cap, "%lld B", bytes);
    else (void)snprintf(out, cap, "%.1f %s", value, units[unit]);
}

static bool read_line(const char * path, char * out, size_t cap)
{
    FILE * file = fopen(path, "r");
    if(file == NULL) return false;
    bool ok = fgets(out, (int)cap, file) != NULL;
    fclose(file);
    if(ok) out[strcspn(out, "\n")] = '\0';
    return ok;
}

static void interface_address(const struct ifaddrs * list, const char * name, char * out, size_t cap)
{
    out[0] = '\0';
    for(const struct ifaddrs * item = list; item != NULL; item = item->ifa_next) {
        if(item->ifa_addr == NULL || item->ifa_addr->sa_family != AF_INET) continue;
        if(strcmp(item->ifa_name, name) != 0) continue;
        const struct sockaddr_in * address = (const struct sockaddr_in *)(const void *)item->ifa_addr;
        if(inet_ntop(AF_INET, &address->sin_addr, out, (socklen_t)cap) == NULL) out[0] = '\0';
        return;
    }
}

int infoand_net_list(const char * sysfs_net, infoand_iface_t * out, int max)
{
    DIR * dir = opendir(sysfs_net);
    if(dir == NULL) return -errno;

    struct ifaddrs * addresses = NULL;
    if(getifaddrs(&addresses) != 0) addresses = NULL;

    int count = 0;
    struct dirent * item;
    while(count < max && (item = readdir(dir)) != NULL) {
        if(item->d_name[0] == '.' || strcmp(item->d_name, "lo") == 0) continue;
        if(strlen(item->d_name) >= sizeof(out->name)) continue;
        infoand_iface_t * iface = &out[count++];
        (void)strcpy(iface->name, item->d_name);
        char path[INFOAND_PATH_MAX];
        (void)snprintf(path, sizeof(path), "%s/%s/operstate", sysfs_net, iface->name);
        if(!read_line(path, iface->state, sizeof(iface->state))) (void)strcpy(iface->state, "unknown");
        interface_address(addresses, iface->name, iface->ipv4, sizeof(iface->ipv4));
    }
    closedir(dir);
    if(addresses != NULL) freeifaddrs(addresses);
    return count;
}

bool infoand_memory(const char * meminfo_path, long long * total, long long * available)
{
    FILE * file = fopen(meminfo_path, "r");
    if(file == NULL) return false;
    long long total_kb = -1, available_kb = -1;
    char line[128];
    while(fgets(line, sizeof(line), file) != NULL) {
        (void)sscanf(line, "MemTotal: %lld", &total_kb);
        (void)sscanf(line, "MemAvailable: %lld", &available_kb);
    }
    fclose(file);
    if(total_kb < 0 || available_kb < 0) return false;
    *total = total_kb * 1024;
    *available = available_kb * 1024;
    return true;
}

bool infoand_uptime(const char * uptime_path, long * seconds)
{
    char line[64];
    return read_line(uptime_path, line, sizeof(line)) && sscanf(line, "%ld", seconds) == 1;
}

bool infoand_storage(const char * path, long long * total, long long * available)
{
    struct statvfs info;
    if(statvfs(path, &info) != 0 || info.f_blocks == 0) return false;
    *total = (long long)info.f_blocks * (long long)info.f_frsize;
    *available = (long long)info.f_bavail * (long long)info.f_frsize;
    return true;
}

bool infoand_battery(const char * sysfs_power, int * percent, char * status, size_t cap)
{
    DIR * dir = opendir(sysfs_power);
    if(dir == NULL) return false;
    bool found = false;
    struct dirent * item;
    while(!found && (item = readdir(dir)) != NULL) {
        if(item->d_name[0] == '.') continue;
        char path[INFOAND_PATH_MAX];
        char value[32];
        (void)snprintf(path, sizeof(path), "%s/%s/type", sysfs_power, item->d_name);
        if(!read_line(path, value, sizeof(value)) || strcmp(value, "Battery") != 0) continue;
        (void)snprintf(path, sizeof(path), "%s/%s/capacity", sysfs_power, item->d_name);
        if(!read_line(path, value, sizeof(value)) || sscanf(value, "%d", percent) != 1) continue;
        if(*percent < 0 || *percent > 100) continue;
        (void)snprintf(path, sizeof(path), "%s/%s/status", sysfs_power, item->d_name);
        if(!read_line(path, status, cap)) (void)snprintf(status, cap, "Unknown");
        found = true;
    }
    closedir(dir);
    return found;
}
