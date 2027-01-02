// In-process host statistics for the Prism menu-bar monitor.
// Network bytes come from the routing sysctl (64-bit if_data64 counters),
// disk I/O and GPU data from IOKit, battery state from IOPowerSources.
// Everything here avoids spawning helper processes on the hot path.
#include <CoreFoundation/CoreFoundation.h>
#include <limits.h>
#include <mach-o/dyld.h>
#include <IOKit/IOKitLib.h>
#include <IOKit/IOCFPlugIn.h>
#include <IOKit/storage/ata/ATASMARTLib.h>
#include <IOKit/storage/nvme/NVMeSMARTLibExternal.h>
#include <IOKit/ps/IOPowerSources.h>
#include <IOKit/ps/IOPSKeys.h>
#include <SystemConfiguration/SystemConfiguration.h>
#include <arpa/inet.h>
#include <ifaddrs.h>
#include <net/if.h>
#include <net/if_dl.h>
#include <net/if_media.h>
#include <net/route.h>
#include <netinet/in.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/ioctl.h>
#include <sys/mount.h>
#include <sys/socket.h>
#include <sys/sysctl.h>
#include <time.h>
#include <unistd.h>

#define PRISM_NET_MAX_IF 64

typedef struct {
    uint64_t rx_bytes;
    uint64_t tx_bytes;
    int32_t interface_count;
    int32_t reserved;
} PrismNetTotals;

typedef struct {
    uint64_t read_bytes;
    uint64_t write_bytes;
    uint64_t capacity_total;
    uint64_t capacity_available;
} PrismDiskInfo;

typedef struct {
    int32_t available;
    int32_t cores;
    int32_t device_util;
    int32_t renderer_util;
    int32_t tiler_util;
    int32_t reserved;
    uint64_t mem_in_use;
    uint64_t mem_allocated;
    char name[128];
    char metal[64];
} PrismGpuInfo;

typedef struct {
    int32_t present;
    int32_t percent;
    int32_t charging;
    int32_t on_ac;
    int32_t minutes_remaining;
    int32_t cycle_count;
    int32_t health_percent;
    int32_t power_mw;
    int32_t temperature_c_x100;
    int32_t design_mah;
    int32_t full_mah;
    int32_t reserved;
    char state[48];
    char source[32];
    int32_t charge_mah;
    int32_t voltage_mv;
    int32_t amperage_ma;
    int32_t design_cycles;
    int32_t adapter_watts;
    int32_t adapter_voltage_mv;
    int32_t adapter_current_ma;
    char serial[64];
    char manufacture_date[24];
    char condition[32];
    char health_text[24];
    char controller[32];
    char adapter_name[64];
} PrismBatteryInfo;

typedef struct {
    int32_t present;
    int32_t percent;
    int32_t charging;
    int32_t on_ac;
    int32_t minutes_remaining;
    int32_t minutes_to_full;
    int32_t voltage_mv;
    int32_t current_ma;
    int32_t reserved;
    char name[64];
    char transport[16];
} PrismUpsInfo;

static void prism_copy_cfstring(CFStringRef s, char *out, size_t cap) {
    if (out == NULL || cap == 0) return;
    out[0] = '\0';
    if (s == NULL || CFGetTypeID(s) != CFStringGetTypeID()) return;
    if (!CFStringGetCString(s, out, (CFIndex)cap, kCFStringEncodingUTF8)) out[0] = '\0';
    out[cap - 1] = '\0';
}

static int prism_cf_int(CFDictionaryRef d, CFStringRef key, int *out) {
    CFTypeRef v = CFDictionaryGetValue(d, key);
    if (v == NULL || CFGetTypeID(v) != CFNumberGetTypeID()) return 0;
    int64_t n = 0;
    if (!CFNumberGetValue((CFNumberRef)v, kCFNumberSInt64Type, &n)) return 0;
    *out = (int)n;
    return 1;
}

static int prism_cf_bool(CFDictionaryRef d, CFStringRef key, int *out) {
    CFTypeRef v = CFDictionaryGetValue(d, key);
    if (v == NULL || CFGetTypeID(v) != CFBooleanGetTypeID()) return 0;
    *out = CFBooleanGetValue((CFBooleanRef)v) ? 1 : 0;
    return 1;
}

// Accepts both CFBoolean and numeric 0/1 properties.
static int prism_cf_truthy(CFDictionaryRef d, CFStringRef key, int *out) {
    CFTypeRef v = CFDictionaryGetValue(d, key);
    if (v == NULL) return 0;
    if (CFGetTypeID(v) == CFBooleanGetTypeID()) {
        *out = CFBooleanGetValue((CFBooleanRef)v) ? 1 : 0;
        return 1;
    }
    if (CFGetTypeID(v) == CFNumberGetTypeID()) {
        int n = 0;
        if (CFNumberGetValue((CFNumberRef)v, kCFNumberIntType, &n)) {
            *out = n != 0 ? 1 : 0;
            return 1;
        }
    }
    return 0;
}

// Tunnel-like and virtual interfaces replicate traffic that is already counted
// on the physical interface beneath them. Counting them would double the rate.
static int prism_net_ignored(const char *name) {
    static const char *prefixes[] = {
        "lo", "utun", "ipsec", "ppp", "awdl", "llw", "anpi", "bridge",
        "gif", "stf", "feth", "vmnet", "vmenet", "iptap", "tap", "tun",
        "XHC", "en5",
    };
    for (size_t i = 0; i < sizeof(prefixes) / sizeof(prefixes[0]); ++i) {
        if (strncmp(name, prefixes[i], strlen(prefixes[i])) == 0) return 1;
    }
    // ap1/ap2 are soft-AP interfaces; keep real "ap" named hardware if any.
    if (strncmp(name, "ap", 2) == 0 && name[2] >= '0' && name[2] <= '9') return 1;
    return 0;
}

static char *prism_net_buf = NULL;
static size_t prism_net_cap = 0;

// if_indextoname() costs ~0.15 ms per call; NET_RT_IFLIST2 has no names, so
// cache index -> name for up-to interfaces. Entries not seen in a scan are
// dropped so index reuse always resolves to a fresh name.
typedef struct {
    unsigned int index;
    char name[IFNAMSIZ];
    int seen;
} PrismIfNameEntry;
static PrismIfNameEntry prism_if_names[64];
static int prism_if_name_n = 0;

static const char *prism_if_name_lookup(unsigned int index) {
    for (int i = 0; i < prism_if_name_n; i++) {
        if (prism_if_names[i].index == index) {
            prism_if_names[i].seen = 1;
            return prism_if_names[i].name;
        }
    }
    char name[IFNAMSIZ];
    name[0] = '\0';
    if (if_indextoname(index, name) == NULL) return NULL;
    if (prism_if_name_n >= 64) {
        memmove(&prism_if_names[0], &prism_if_names[1], (size_t)(63) * sizeof(prism_if_names[0]));
        prism_if_name_n = 63;
    }
    PrismIfNameEntry *e = &prism_if_names[prism_if_name_n++];
    e->index = index;
    memset(e->name, 0, sizeof(e->name));
    strncpy(e->name, name, sizeof(e->name) - 1);
    e->seen = 1;
    return e->name;
}

static void prism_if_name_sweep(void) {
    int keep = 0;
    for (int i = 0; i < prism_if_name_n; i++) {
        if (prism_if_names[i].seen) {
            if (keep != i) prism_if_names[keep] = prism_if_names[i];
            keep++;
        } else {
            prism_if_names[i].seen = 0;
        }
    }
    prism_if_name_n = keep;
}

int prism_net_totals(PrismNetTotals *out) {
    if (out == NULL) return -1;
    memset(out, 0, sizeof(*out));
    int mib[6] = { CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0 };
    if (prism_net_buf == NULL) {
        size_t need = 0;
        if (sysctl(mib, 6, NULL, &need, NULL, 0) != 0 || need == 0) return -1;
        prism_net_buf = (char *)malloc(need);
        if (prism_net_buf == NULL) return -1;
        prism_net_cap = need;
    }
    size_t len = prism_net_cap;
    if (sysctl(mib, 6, prism_net_buf, &len, NULL, 0) != 0) {
        size_t need = 0;
        if (sysctl(mib, 6, NULL, &need, NULL, 0) != 0 || need == 0) return -1;
        char *grown = (char *)realloc(prism_net_buf, need);
        if (grown == NULL) return -1;
        prism_net_buf = grown;
        prism_net_cap = need;
        len = need;
        if (sysctl(mib, 6, prism_net_buf, &len, NULL, 0) != 0) return -1;
    }
    for (int i = 0; i < prism_if_name_n; i++) prism_if_names[i].seen = 0;
    char *p = prism_net_buf;
    char *end = prism_net_buf + len;
    while (p + sizeof(struct if_msghdr) <= end) {
        struct if_msghdr *ifm = (struct if_msghdr *)p;
        if (ifm->ifm_msglen == 0) break;
        if (ifm->ifm_type == RTM_IFINFO2 && p + sizeof(struct if_msghdr2) <= end) {
            struct if_msghdr2 *ifm2 = (struct if_msghdr2 *)p;
            if ((ifm2->ifm_flags & IFF_UP) && !(ifm2->ifm_flags & IFF_LOOPBACK)) {
                const char *name = prism_if_name_lookup(ifm2->ifm_index);
                if (name != NULL && !prism_net_ignored(name)) {
                    out->rx_bytes += ifm2->ifm_data.ifi_ibytes;
                    out->tx_bytes += ifm2->ifm_data.ifi_obytes;
                    out->interface_count += 1;
                }
            }
        }
        p += ifm->ifm_msglen;
    }
    prism_if_name_sweep();
    return 0;
}

// Active network adapters with friendly names from SystemConfiguration and
// their primary IPv4/IPv6 addresses. Covers Ethernet, Wi-Fi, USB LAN dongles,
// Thunderbolt Bridge and active VPN tunnels (Tailscale and generic utun).
// Output arrays use fixed strides: names 64, bsds 16, ipv4s 64, ipv6s 96.
// kinds: 0 wired, 1 Wi-Fi, 2 VPN/tunnel, 3 bridge.
typedef struct {
    char bsd[16];
    char name[64];
    int32_t kind;
} PrismNetIfaceMeta;

typedef struct {
    char name[64];
} PrismNetVpnName;

typedef struct {
    char bsd[IFNAMSIZ];
    char name[64];
    int32_t kind;
    unsigned int flags;
    int has_v4, has_v6;
    char ipv4[64];
    char ipv6[96];
} PrismNetIfaceEntry;

static int prism_net_iface_ignored(const char *name) {
    static const char *prefixes[] = { "lo", "awdl", "llw", "anpi", "ap", "pktap", "gif", "stf", "vmenet" };
    for (size_t i = 0; i < sizeof(prefixes) / sizeof(prefixes[0]); i++) {
        size_t len = strlen(prefixes[i]);
        if (strncmp(name, prefixes[i], len) == 0) return 1;
    }
    return 0;
}

static int prism_net_iface_kind(CFStringRef type) {
    if (type == NULL || CFGetTypeID(type) != CFStringGetTypeID()) return 0;
    if (CFEqual(type, CFSTR("IEEE80211"))) return 1;
    if (CFEqual(type, CFSTR("Bridge"))) return 3;
    if (CFEqual(type, CFSTR("VPN"))) return 2;
    return 0;
}

static int prism_net_iface_is_tailscale_v4(const char *s) {
    struct in_addr a;
    if (s == NULL || s[0] == '\0' || inet_pton(AF_INET, s, &a) != 1) return 0;
    uint32_t v = ntohl(a.s_addr);
    return ((v >> 24) == 100u) && (((v >> 16) & 0xC0u) == 64u);
}

static int prism_net_iface_is_tailscale_v6(const char *s) {
    struct in6_addr a;
    if (s == NULL || s[0] == '\0' || inet_pton(AF_INET6, s, &a) != 1) return 0;
    return a.s6_addr[0] == 0xfd && a.s6_addr[1] == 0x7a && a.s6_addr[2] == 0x11 &&
           a.s6_addr[3] == 0x5c && a.s6_addr[4] == 0xa1 && a.s6_addr[5] == 0xe0;
}

static int prism_net_iface_lower_contains(const char *haystack, const char *needle) {
    if (haystack == NULL || needle == NULL) return 0;
    char lower[96];
    size_t n = strlen(haystack);
    if (n >= sizeof(lower)) n = sizeof(lower) - 1;
    for (size_t i = 0; i < n; i++) {
        char ch = haystack[i];
        lower[i] = (ch >= 'A' && ch <= 'Z') ? (char)(ch + 32) : ch;
    }
    lower[n] = '\0';
    return strstr(lower, needle) != NULL;
}

static PrismNetIfaceEntry *prism_net_iface_entry(PrismNetIfaceEntry *entries, int *count, const char *name) {
    for (int i = 0; i < *count; i++) {
        if (strcmp(entries[i].bsd, name) == 0) return &entries[i];
    }
    if (*count >= 64) return NULL;
    PrismNetIfaceEntry *e = &entries[(*count)++];
    memset(e, 0, sizeof(*e));
    strncpy(e->bsd, name, IFNAMSIZ - 1);
    return e;
}

static int prism_net_iface_rank(int kind) {
    switch (kind) {
        case 0: return 0;
        case 1: return 1;
        case 3: return 2;
        default: return 3;
    }
}

static int prism_net_iface_cmp(const void *a, const void *b) {
    const PrismNetIfaceEntry *x = (const PrismNetIfaceEntry *)a;
    const PrismNetIfaceEntry *y = (const PrismNetIfaceEntry *)b;
    int rx = prism_net_iface_rank(x->kind), ry = prism_net_iface_rank(y->kind);
    if (rx != ry) return rx < ry ? -1 : 1;
    return strcmp(x->bsd, y->bsd);
}

static void prism_net_iface_put(char *dst, size_t cap, const char *src) {
    if (dst == NULL || cap == 0) return;
    memset(dst, 0, cap);
    if (src != NULL) strncpy(dst, src, cap - 1);
}

static PrismNetIfaceMeta prism_iface_meta_cache[64];
static int prism_iface_meta_n = 0;
static PrismNetVpnName prism_vpn_cache[8];
static int prism_vpn_n = 0;
static double prism_iface_meta_at = 0.0;
// Interfaces SystemConfiguration does not name (e.g. virtual adapters) are
// remembered so they do not trigger a metadata refresh on every poll.
static char prism_iface_unknown_bsd[64][16];
static int prism_iface_unknown_n = 0;
static char prism_iface_tunnel_seen[8][16];
static int prism_iface_tunnel_n = 0;

static double prism_monotonic_seconds(void) {
    struct timespec ts;
    if (clock_gettime(CLOCK_MONOTONIC, &ts) == 0) {
        return (double)ts.tv_sec + (double)ts.tv_nsec / 1e9;
    }
    return 0.0;
}

static int prism_net_iface_is_tunnel(const char *bsd) {
    return strncmp(bsd, "utun", 4) == 0 || strncmp(bsd, "ppp", 3) == 0 ||
           strncmp(bsd, "ipsec", 5) == 0 || strncmp(bsd, "tun", 3) == 0;
}

// SystemConfiguration lookups (SCPreferences / SCNetworkServiceCopyAll) cost
// ~35-45 ms on macOS 27. Interface names/types change rarely, so cache the
// metadata and refresh it at most every 5 minutes or when an active interface
// is missing from the cache. getifaddrs + ioctl stay fresh every call.
static void prism_net_iface_refresh_meta(void) {
    prism_iface_meta_n = 0;
    prism_vpn_n = 0;
    prism_iface_unknown_n = 0;
    prism_iface_tunnel_n = 0;
    SCPreferencesRef prefs = SCPreferencesCreate(kCFAllocatorDefault, CFSTR("com.rbalage.prism"), NULL);
    CFArrayRef services = prefs != NULL ? SCNetworkServiceCopyAll(prefs) : NULL;
    if (services != NULL) {
        CFIndex count = CFArrayGetCount(services);
        for (CFIndex i = 0; i < count; i++) {
            SCNetworkServiceRef svc = (SCNetworkServiceRef)CFArrayGetValueAtIndex(services, i);
            SCNetworkInterfaceRef iface = svc != NULL ? SCNetworkServiceGetInterface(svc) : NULL;
            if (iface == NULL) continue;
            CFStringRef type = SCNetworkInterfaceGetInterfaceType(iface);
            CFStringRef name = SCNetworkServiceGetName(svc);
            if (name == NULL) name = SCNetworkInterfaceGetLocalizedDisplayName(iface);
            CFStringRef bsd = SCNetworkInterfaceGetBSDName(iface);
            char name_buf[64], bsd_buf[16];
            prism_copy_cfstring(name, name_buf, sizeof(name_buf));
            prism_copy_cfstring(bsd, bsd_buf, sizeof(bsd_buf));
            int kind = prism_net_iface_kind(type);
            if (bsd_buf[0] != '\0') {
                if (prism_iface_meta_n < 64) {
                    PrismNetIfaceMeta *m = &prism_iface_meta_cache[prism_iface_meta_n++];
                    memset(m, 0, sizeof(*m));
                    strncpy(m->bsd, bsd_buf, sizeof(m->bsd) - 1);
                    strncpy(m->name, name_buf, sizeof(m->name) - 1);
                    m->kind = kind;
                }
            } else if (kind == 2 && SCNetworkServiceGetEnabled(svc) && prism_vpn_n < 8 && name_buf[0] != '\0') {
                PrismNetVpnName *v = &prism_vpn_cache[prism_vpn_n++];
                memset(v, 0, sizeof(*v));
                strncpy(v->name, name_buf, sizeof(v->name) - 1);
            }
        }
        CFRelease(services);
    }
    if (prefs != NULL) CFRelease(prefs);
    CFArrayRef hardware = SCNetworkInterfaceCopyAll();
    if (hardware != NULL) {
        CFIndex count = CFArrayGetCount(hardware);
        for (CFIndex i = 0; i < count; i++) {
            SCNetworkInterfaceRef iface = (SCNetworkInterfaceRef)CFArrayGetValueAtIndex(hardware, i);
            char bsd_buf[16], name_buf[64];
            prism_copy_cfstring(SCNetworkInterfaceGetBSDName(iface), bsd_buf, sizeof(bsd_buf));
            prism_copy_cfstring(SCNetworkInterfaceGetLocalizedDisplayName(iface), name_buf, sizeof(name_buf));
            if (bsd_buf[0] == '\0') continue;
            int found = 0;
            for (int j = 0; j < prism_iface_meta_n; j++) {
                if (strcmp(prism_iface_meta_cache[j].bsd, bsd_buf) == 0) {
                    found = 1;
                    if (prism_iface_meta_cache[j].name[0] == '\0') strncpy(prism_iface_meta_cache[j].name, name_buf, sizeof(prism_iface_meta_cache[j].name) - 1);
                    break;
                }
            }
            if (!found && prism_iface_meta_n < 64) {
                PrismNetIfaceMeta *m = &prism_iface_meta_cache[prism_iface_meta_n++];
                memset(m, 0, sizeof(*m));
                strncpy(m->bsd, bsd_buf, sizeof(m->bsd) - 1);
                strncpy(m->name, name_buf, sizeof(m->name) - 1);
                m->kind = prism_net_iface_kind(SCNetworkInterfaceGetInterfaceType(iface));
            }
        }
        CFRelease(hardware);
    }
    prism_iface_meta_at = prism_monotonic_seconds();
}

int32_t prism_net_interfaces(char *names, char *bsds, int32_t *kinds, char *ipv4s, char *ipv6s, int32_t max) {
    if (names == NULL || bsds == NULL || kinds == NULL || ipv4s == NULL || ipv6s == NULL || max <= 0) return -1;
    if (max > 16) max = 16;

    PrismNetIfaceEntry entries[64];
    int entry_n = 0;
    struct ifaddrs *addrs = NULL;
    if (getifaddrs(&addrs) == 0) {
        for (struct ifaddrs *a = addrs; a != NULL; a = a->ifa_next) {
            if (a->ifa_name == NULL) continue;
            PrismNetIfaceEntry *e = prism_net_iface_entry(entries, &entry_n, a->ifa_name);
            if (e == NULL) continue;
            e->flags |= a->ifa_flags;
            if (a->ifa_addr == NULL) continue;
            if (a->ifa_addr->sa_family == AF_INET) {
                struct sockaddr_in *sin = (struct sockaddr_in *)a->ifa_addr;
                char buf[INET_ADDRSTRLEN] = { 0 };
                if (inet_ntop(AF_INET, &sin->sin_addr, buf, sizeof(buf)) != NULL) {
                    uint32_t addr = ntohl(sin->sin_addr.s_addr);
                    if ((addr >> 24) != 127u) {
                        int is_linklocal = ((addr >> 16) == 0xA9FEu);
                        if (e->has_v4) {
                            // Allow a real DHCP address to replace an earlier link-local one.
                            struct in_addr old_addr;
                            int old_linklocal = inet_pton(AF_INET, e->ipv4, &old_addr) == 1 &&
                                ((ntohl(old_addr.s_addr) >> 16) == 0xA9FEu);
                            if (!(old_linklocal && !is_linklocal)) continue;
                        }
                        strncpy(e->ipv4, buf, sizeof(e->ipv4) - 1);
                        e->ipv4[sizeof(e->ipv4) - 1] = '\0';
                        e->has_v4 = 1;
                    }
                }
            } else if (a->ifa_addr->sa_family == AF_INET6 && !e->has_v6) {
                struct sockaddr_in6 *sin6 = (struct sockaddr_in6 *)a->ifa_addr;
                if (IN6_IS_ADDR_LINKLOCAL(&sin6->sin6_addr) || IN6_IS_ADDR_LOOPBACK(&sin6->sin6_addr) ||
                    IN6_IS_ADDR_MULTICAST(&sin6->sin6_addr)) continue;
                if (inet_ntop(AF_INET6, &sin6->sin6_addr, e->ipv6, sizeof(e->ipv6)) != NULL) e->has_v6 = 1;
            }
        }
        freeifaddrs(addrs);
    }

    double now = prism_monotonic_seconds();
    double age = (now > 0.0 && prism_iface_meta_at > 0.0) ? now - prism_iface_meta_at : 1e9;
    int stale = age >= 300.0;
    if (!stale) {
        for (int i = 0; i < entry_n; i++) {
            PrismNetIfaceEntry *e = &entries[i];
            if (!(e->flags & IFF_UP) || (e->flags & IFF_LOOPBACK)) continue;
            if (prism_net_iface_ignored(e->bsd)) continue;
            if (prism_net_iface_is_tunnel(e->bsd)) {
                // A newly appeared VPN tunnel should pick up its service name
                // without waiting for the full 5-minute refresh; rate-limit the
                // heuristic so a flapping tunnel cannot cause repeated scans.
                if ((e->has_v4 || e->has_v6) && age >= 30.0) {
                    int seen = 0;
                    for (int j = 0; j < prism_iface_tunnel_n; j++) {
                        if (strcmp(prism_iface_tunnel_seen[j], e->bsd) == 0) { seen = 1; break; }
                    }
                    if (!seen) stale = 1;
                }
                continue;
            }
            int known = 0;
            for (int j = 0; j < prism_iface_meta_n; j++) {
                if (strcmp(prism_iface_meta_cache[j].bsd, e->bsd) == 0) { known = 1; break; }
            }
            for (int j = 0; j < prism_iface_unknown_n && !known; j++) {
                if (strcmp(prism_iface_unknown_bsd[j], e->bsd) == 0) known = 1;
            }
            if (!known) { stale = 1; break; }
        }
    }
    if (stale) {
        prism_net_iface_refresh_meta();
        // Remember active interfaces the metadata pass could not name, and the
        // active tunnels it already considered, until the next full refresh.
        for (int i = 0; i < entry_n; i++) {
            PrismNetIfaceEntry *e = &entries[i];
            if (!(e->flags & IFF_UP) || (e->flags & IFF_LOOPBACK)) continue;
            if (prism_net_iface_ignored(e->bsd)) continue;
            if (prism_net_iface_is_tunnel(e->bsd)) {
                if ((e->has_v4 || e->has_v6) && prism_iface_tunnel_n < 8) {
                    int dup = 0;
                    for (int j = 0; j < prism_iface_tunnel_n; j++) {
                        if (strcmp(prism_iface_tunnel_seen[j], e->bsd) == 0) { dup = 1; break; }
                    }
                    if (!dup) {
                        strncpy(prism_iface_tunnel_seen[prism_iface_tunnel_n], e->bsd, 15);
                        prism_iface_tunnel_seen[prism_iface_tunnel_n][15] = '\0';
                        prism_iface_tunnel_n++;
                    }
                }
                continue;
            }
            int mapped = 0;
            for (int j = 0; j < prism_iface_meta_n; j++) {
                if (strcmp(prism_iface_meta_cache[j].bsd, e->bsd) == 0) { mapped = 1; break; }
            }
            if (!mapped && prism_iface_unknown_n < 64) {
                strncpy(prism_iface_unknown_bsd[prism_iface_unknown_n], e->bsd, 15);
                prism_iface_unknown_bsd[prism_iface_unknown_n][15] = '\0';
                prism_iface_unknown_n++;
            }
        }
    }

    int sock = socket(AF_INET, SOCK_DGRAM, 0);
    PrismNetIfaceEntry active[64];
    int active_n = 0;
    for (int i = 0; i < entry_n; i++) {
        PrismNetIfaceEntry *e = &entries[i];
        if (prism_net_iface_ignored(e->bsd)) continue;
        int tunnel = prism_net_iface_is_tunnel(e->bsd);
        PrismNetIfaceEntry out = *e;
        out.kind = 0;
        out.name[0] = '\0';
        int mapped = 0;
        for (int j = 0; j < prism_iface_meta_n; j++) {
            if (strcmp(prism_iface_meta_cache[j].bsd, e->bsd) == 0) {
                mapped = 1;
                out.kind = prism_iface_meta_cache[j].kind;
                strncpy(out.name, prism_iface_meta_cache[j].name, sizeof(out.name) - 1);
                break;
            }
        }
        if (tunnel && !mapped) out.kind = 2;
        int is_active = 0;
        if (tunnel) {
            is_active = (out.flags & IFF_UP) && (out.flags & IFF_RUNNING) && (out.has_v4 || out.has_v6);
            if (is_active) {
                int tailscale = prism_net_iface_is_tailscale_v4(out.ipv4) || prism_net_iface_is_tailscale_v6(out.ipv6);
                int matched = 0;
                if (tailscale) {
                    for (int j = 0; j < prism_vpn_n; j++) {
                        if (prism_net_iface_lower_contains(prism_vpn_cache[j].name, "tailscale")) {
                            memset(out.name, 0, sizeof(out.name));
                            strncpy(out.name, prism_vpn_cache[j].name, sizeof(out.name) - 1);
                            matched = 1;
                            break;
                        }
                    }
                }
                if (!matched && prism_vpn_n == 1) {
                    memset(out.name, 0, sizeof(out.name));
                    strncpy(out.name, prism_vpn_cache[0].name, sizeof(out.name) - 1);
                }
            }
        } else {
            if (!mapped) continue;
            struct ifmediareq ifmr;
            memset(&ifmr, 0, sizeof(ifmr));
            strncpy(ifmr.ifm_name, e->bsd, IFNAMSIZ - 1);
            int rc = sock >= 0 ? ioctl(sock, SIOCGIFMEDIA, &ifmr) : -1;
            if (rc == 0 && (ifmr.ifm_status & IFM_AVALID) != 0) {
                is_active = (ifmr.ifm_status & IFM_ACTIVE) != 0;
            } else {
                is_active = (out.flags & IFF_UP) && (out.flags & IFF_RUNNING) && (out.has_v4 || out.has_v6);
            }
        }
        if (is_active && active_n < 64) active[active_n++] = out;
    }
    if (sock >= 0) close(sock);
    qsort(active, (size_t)active_n, sizeof(active[0]), prism_net_iface_cmp);

    int32_t written = 0;
    for (int i = 0; i < active_n && written < max; i++) {
        prism_net_iface_put(names + (size_t)written * 64u, 64, active[i].name);
        prism_net_iface_put(bsds + (size_t)written * 16u, 16, active[i].bsd);
        kinds[written] = active[i].kind;
        prism_net_iface_put(ipv4s + (size_t)written * 64u, 64, active[i].ipv4);
        prism_net_iface_put(ipv6s + (size_t)written * 96u, 96, active[i].ipv6);
        ++written;
    }
    return written;
}

// Primary IPv4 address of the first active, non-loopback, non-tunnel interface.
int prism_primary_ipv4(char *out, size_t cap) {
    if (out == NULL || cap == 0) return -1;
    out[0] = '\0';
    struct ifaddrs *list = NULL;
    if (getifaddrs(&list) != 0) return -1;
    for (struct ifaddrs *a = list; a != NULL; a = a->ifa_next) {
        if (a->ifa_addr == NULL || a->ifa_addr->sa_family != AF_INET) continue;
        if ((a->ifa_flags & IFF_UP) == 0 || (a->ifa_flags & IFF_LOOPBACK) != 0) continue;
        if (a->ifa_name == NULL || prism_net_ignored(a->ifa_name)) continue;
        struct sockaddr_in *sin = (struct sockaddr_in *)a->ifa_addr;
        if (inet_ntop(AF_INET, &sin->sin_addr, out, (socklen_t)cap) != NULL) {
            freeifaddrs(list);
            return 0;
        }
    }
    freeifaddrs(list);
    return -1;
}

static io_object_t prism_disk_services[8];
static int prism_disk_service_count = 0;
static int prism_disk_ticks = 0;

static void prism_disk_scan(void) {
    for (int i = 0; i < prism_disk_service_count; i++) {
        if (prism_disk_services[i] != 0) IOObjectRelease(prism_disk_services[i]);
        prism_disk_services[i] = 0;
    }
    prism_disk_service_count = 0;
    io_iterator_t it = 0;
    if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOBlockStorageDriver"), &it) != KERN_SUCCESS) return;
    io_object_t svc;
    while ((svc = IOIteratorNext(it)) != 0) {
        if (prism_disk_service_count < 8) {
            prism_disk_services[prism_disk_service_count++] = svc;
        } else {
            IOObjectRelease(svc);
        }
    }
    IOObjectRelease(it);
}

#define PRISM_VOLUME_CACHE_MAX 32
#define PRISM_VOLUME_REFRESH_MS 15000ull
#define PRISM_VOLUME_QUEUE_MAX 32

typedef struct {
    char mount[PATH_MAX];
    uint64_t available;      // 0 means the volume does not expose the key (SMB)
    uint64_t expires_ms;
    int valid;
    int fetching;
} PrismVolumeCacheEntry;

static PrismVolumeCacheEntry prism_volume_cache[PRISM_VOLUME_CACHE_MAX];
static int prism_volume_cache_next = 0;
static pthread_mutex_t prism_volume_lock = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t prism_volume_cond = PTHREAD_COND_INITIALIZER;
static int prism_volume_worker_started = 0;
static char prism_volume_queue[PRISM_VOLUME_QUEUE_MAX][PATH_MAX];
static int prism_volume_queue_head = 0;
static int prism_volume_queue_tail = 0;
static int prism_volume_queue_count = 0;

static uint64_t prism_monotonic_ms(void) {
    struct timespec ts;
    if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0) return 0;
    return (uint64_t)ts.tv_sec * 1000ull + (uint64_t)ts.tv_nsec / 1000000ull;
}

// CFURL lookup returns 1 with a positive byte count for Finder-style
// "available for important usage"; 0 means unsupported/zero (SMB), so the
// caller keeps statfs f_bavail.
static int prism_volume_lookup_important(const char *mount, uint64_t *out) {
    if (mount == NULL || mount[0] == '\0' || out == NULL) return 0;
    int ok = 0;
    CFURLRef url = CFURLCreateFromFileSystemRepresentation(kCFAllocatorDefault, (const UInt8 *)mount, (CFIndex)strlen(mount), true);
    if (url != NULL) {
        CFTypeRef value = NULL;
        if (CFURLCopyResourcePropertyForKey(url, kCFURLVolumeAvailableCapacityForImportantUsageKey, &value, NULL) && value != NULL) {
            if (CFGetTypeID(value) == CFNumberGetTypeID()) {
                int64_t bytes = 0;
                if (CFNumberGetValue((CFNumberRef)value, kCFNumberSInt64Type, &bytes) && bytes > 0) {
                    *out = (uint64_t)bytes;
                    ok = 1;
                }
            }
        }
        if (value != NULL) CFRelease(value);
        CFRelease(url);
    }
    return ok;
}

static void *prism_volume_worker(void *arg) {
    (void)arg;
    for (;;) {
        char mount[PATH_MAX];
        pthread_mutex_lock(&prism_volume_lock);
        while (prism_volume_queue_count <= 0) {
            pthread_cond_wait(&prism_volume_cond, &prism_volume_lock);
        }
        memcpy(mount, prism_volume_queue[prism_volume_queue_head], sizeof(mount));
        prism_volume_queue_head = (prism_volume_queue_head + 1) % PRISM_VOLUME_QUEUE_MAX;
        prism_volume_queue_count -= 1;
        pthread_mutex_unlock(&prism_volume_lock);

        uint64_t available = 0;
        int ok = prism_volume_lookup_important(mount, &available);
        uint64_t now = prism_monotonic_ms();
        pthread_mutex_lock(&prism_volume_lock);
        for (int i = 0; i < PRISM_VOLUME_CACHE_MAX; ++i) {
            PrismVolumeCacheEntry *e = &prism_volume_cache[i];
            if (e->valid && strcmp(e->mount, mount) == 0) {
                e->available = ok ? available : 0;
                e->expires_ms = now + PRISM_VOLUME_REFRESH_MS;
                e->fetching = 0;
                break;
            }
        }
        pthread_mutex_unlock(&prism_volume_lock);
    }
    return NULL;
}

static int prism_volume_enqueue_locked(const char *mount) {
    if (!prism_volume_worker_started) {
        pthread_t thread;
        if (pthread_create(&thread, NULL, prism_volume_worker, NULL) != 0) return 0;
        pthread_detach(thread);
        prism_volume_worker_started = 1;
    }
    if (prism_volume_queue_count >= PRISM_VOLUME_QUEUE_MAX) return 0;
    int tail = prism_volume_queue_tail;
    memset(prism_volume_queue[tail], 0, sizeof(prism_volume_queue[tail]));
    snprintf(prism_volume_queue[tail], sizeof(prism_volume_queue[tail]), "%s", mount);
    prism_volume_queue_tail = (tail + 1) % PRISM_VOLUME_QUEUE_MAX;
    prism_volume_queue_count += 1;
    pthread_cond_signal(&prism_volume_cond);
    return 1;
}

// Finder/macOS count purgeable space as available for important usage; statfs
// f_bavail does not. The first lookup for a local mount is synchronous (startup
// or volume attach); later refreshes run on a worker thread and return the
// cached value, so the 1 Hz UI loop never blocks on CacheDelete/CFURL (5-15 ms).
// The 15 s TTL keeps background refresh overhead small while staying close to
// Finder's free-space value; network mounts use statfs directly.
static uint64_t prism_volume_available_important(const char *mount, uint64_t fallback, uint64_t total) {
    if (mount == NULL || mount[0] == '\0') return fallback;
    uint64_t now = prism_monotonic_ms();
    PrismVolumeCacheEntry *entry = NULL;
    int first = 0;
    pthread_mutex_lock(&prism_volume_lock);
    for (int i = 0; i < PRISM_VOLUME_CACHE_MAX; ++i) {
        if (prism_volume_cache[i].valid && strcmp(prism_volume_cache[i].mount, mount) == 0) {
            entry = &prism_volume_cache[i];
            break;
        }
    }
    if (entry == NULL) {
        int slot = prism_volume_cache_next;
        prism_volume_cache_next = (prism_volume_cache_next + 1) % PRISM_VOLUME_CACHE_MAX;
        entry = &prism_volume_cache[slot];
        memset(entry, 0, sizeof(*entry));
        snprintf(entry->mount, sizeof(entry->mount), "%s", mount);
        entry->valid = 1;
        entry->fetching = 1;
        entry->expires_ms = 0;
        first = 1;
    } else if (now >= entry->expires_ms && !entry->fetching) {
        if (prism_volume_enqueue_locked(entry->mount)) {
            entry->fetching = 1;
        } else {
            // Worker could not start or queue was full; retry on a later tick.
            entry->expires_ms = now + 500ull;
        }
    }
    uint64_t cached = entry->available;
    pthread_mutex_unlock(&prism_volume_lock);

    if (first) {
        uint64_t available = 0;
        int ok = prism_volume_lookup_important(mount, &available);
        pthread_mutex_lock(&prism_volume_lock);
        // The slot could have been reused if many mounts appeared at once;
        // only update it when it still belongs to this mount.
        if (entry->valid && strcmp(entry->mount, mount) == 0) {
            entry->available = ok ? available : 0;
            entry->expires_ms = prism_monotonic_ms() + PRISM_VOLUME_REFRESH_MS;
            entry->fetching = 0;
        }
        pthread_mutex_unlock(&prism_volume_lock);
        uint64_t result = ok ? available : fallback;
        if (total > 0 && result > total) result = total;
        return result;
    }
    uint64_t result = cached > 0 ? cached : fallback;
    if (total > 0 && result > total) result = total;
    return result;
}

int prism_disk_info(PrismDiskInfo *out) {
    if (out == NULL) return -1;
    memset(out, 0, sizeof(*out));
    if (prism_disk_service_count == 0 || prism_disk_ticks >= 120) {
        prism_disk_scan();
        prism_disk_ticks = 0;
    }
    prism_disk_ticks += 1;
    for (int i = 0; i < prism_disk_service_count; i++) {
        CFTypeRef stats = IORegistryEntryCreateCFProperty(prism_disk_services[i], CFSTR("Statistics"), kCFAllocatorDefault, 0);
        if (stats == NULL) continue;
        if (CFGetTypeID(stats) == CFDictionaryGetTypeID()) {
            CFDictionaryRef d = (CFDictionaryRef)stats;
            CFTypeRef r = CFDictionaryGetValue(d, CFSTR("Bytes (Read)"));
            CFTypeRef w = CFDictionaryGetValue(d, CFSTR("Bytes (Write)"));
            int64_t rv = 0, wv = 0;
            if (r != NULL && CFGetTypeID(r) == CFNumberGetTypeID()) CFNumberGetValue((CFNumberRef)r, kCFNumberSInt64Type, &rv);
            if (w != NULL && CFGetTypeID(w) == CFNumberGetTypeID()) CFNumberGetValue((CFNumberRef)w, kCFNumberSInt64Type, &wv);
            if (rv > 0) out->read_bytes += (uint64_t)rv;
            if (wv > 0) out->write_bytes += (uint64_t)wv;
        }
        CFRelease(stats);
    }
    struct statfs sfs;
    if (statfs("/", &sfs) == 0) {
        uint64_t bsize = (uint64_t)sfs.f_bsize;
        out->capacity_total = (uint64_t)sfs.f_blocks * bsize;
        uint64_t fallback = (uint64_t)sfs.f_bavail * bsize;
        out->capacity_available = prism_volume_available_important("/", fallback, out->capacity_total);
    }
    return 0;
}

// Enumerates user-visible mounted volumes: "/" (kind 0) plus every browsable
// mount under /Volumes (kind 1 local, e.g. USB/Thunderbolt SSD/HDD/NVMe; kind 2
// network/NAS). Fixed strides: names 64, mounts 256, fstypes 32 bytes.
int32_t prism_disk_volumes(char *names, char *mounts, char *fstypes,
                           int32_t *kinds, uint64_t *totals, uint64_t *available, int32_t max) {
    if (names == NULL || mounts == NULL || fstypes == NULL || kinds == NULL ||
        totals == NULL || available == NULL || max <= 0) return -1;
    int count = getfsstat(NULL, 0, MNT_NOWAIT);
    if (count <= 0) return 0;
    struct statfs *buf = (struct statfs *)malloc((size_t)count * sizeof(struct statfs));
    if (buf == NULL) return -1;
    count = getfsstat(buf, count * (int)sizeof(struct statfs), MNT_NOWAIT);
    int n = 0;
    for (int i = 0; i < count && n < max; ++i) {
        struct statfs *s = &buf[i];
        const char *mnt = s->f_mntonname;
        int kind = -1;
        if (strcmp(mnt, "/") == 0) {
            kind = 0;
        } else if (strncmp(mnt, "/Volumes/", 9) == 0 && mnt[9] != '\0' && mnt[9] != '.') {
            if ((s->f_flags & MNT_DONTBROWSE) != 0) continue;
            kind = (s->f_flags & MNT_LOCAL) ? 1 : 2;
        } else {
            continue;
        }
        const char *base = strrchr(mnt, '/');
        const char *name = (base != NULL && base[1] != '\0') ? base + 1 : "Macintosh HD";
        char *dstN = names + n * 64;
        char *dstM = mounts + n * 256;
        char *dstF = fstypes + n * 32;
        memset(dstN, 0, 64);
        memset(dstM, 0, 256);
        memset(dstF, 0, 32);
        strncpy(dstN, name, 63);
        strncpy(dstM, mnt, 255);
        strncpy(dstF, s->f_fstypename, 31);
        kinds[n] = kind;
        uint64_t total = (uint64_t)s->f_blocks * (uint64_t)s->f_bsize;
        uint64_t fallback = (uint64_t)s->f_bavail * (uint64_t)s->f_bsize;
        totals[n] = total;
        // Network shares (SMB/AFP/NFS) do not expose a meaningful important-usage
        // value and may block in CacheDelete; use statfs directly for them.
        available[n] = (s->f_flags & MNT_LOCAL) ? prism_volume_available_important(mnt, fallback, total) : fallback;
        ++n;
    }
    free(buf);
    return (int32_t)n;
}

static void prism_drive_char(CFDictionaryRef props, CFStringRef dict_key, CFStringRef key, char *out, size_t cap) {
    if (out == NULL || cap == 0) return;
    out[0] = '\0';
    CFTypeRef d = CFDictionaryGetValue(props, dict_key);
    if (d == NULL || CFGetTypeID(d) != CFDictionaryGetTypeID()) return;
    CFTypeRef v = CFDictionaryGetValue((CFDictionaryRef)d, key);
    if (v != NULL && CFGetTypeID(v) == CFStringGetTypeID()) prism_copy_cfstring((CFStringRef)v, out, cap);
}

// ATA SMART attributes live in the first 362 bytes of ATASMARTData: a 2-byte
// revision followed by 30 12-byte entries (id, flags[2], value, worst, raw[6]).
// Attribute 194 is Temperature; 190 (Airflow Temperature) is a common fallback
// (the Samsung T5, for example, exposes its temperature there).
static int prism_smart_ata_temperature(io_object_t svc, double *out_c) {
    IOCFPlugInInterface **plugin = NULL;
    SInt32 score = 0;
    if (IOCreatePlugInInterfaceForService(svc, kIOATASMARTUserClientTypeID, kIOCFPlugInInterfaceID, &plugin, &score) != KERN_SUCCESS ||
        plugin == NULL) return 0;
    int ok = 0;
    IOATASMARTInterface **smart = NULL;
    HRESULT hr = (*plugin)->QueryInterface(plugin, CFUUIDGetUUIDBytes(kIOATASMARTInterfaceID), (LPVOID *)&smart);
    if (hr == S_OK && smart != NULL) {
        ATASMARTData data;
        memset(&data, 0, sizeof(data));
        if ((*smart)->SMARTReadData(smart, &data) == kIOReturnSuccess) {
            int t194 = -1, t190 = -1;
            for (int i = 0; i < 30; i++) {
                const unsigned char *e = (const unsigned char *)data.vendorSpecific1 + 2 + i * 12;
                int id = e[0];
                int raw0 = e[5];
                if (raw0 < 5 || raw0 > 100) continue;
                if (id == 194) t194 = raw0;
                else if (id == 190) t190 = raw0;
            }
            int t = t194 >= 0 ? t194 : t190;
            if (t >= 0) { *out_c = (double)t; ok = 1; }
        }
        (*smart)->Release(smart);
    }
    IODestroyPlugInInterface(plugin);
    return ok;
}

// Reads the 512-byte NVMe SMART / health log through the public IOKit plugin.
static int prism_smart_nvme_read(io_object_t svc, NVMeSMARTData *out) {
    if (out == NULL) return 0;
    IOCFPlugInInterface **plugin = NULL;
    SInt32 score = 0;
    if (IOCreatePlugInInterfaceForService(svc, kIONVMeSMARTUserClientTypeID, kIOCFPlugInInterfaceID, &plugin, &score) != KERN_SUCCESS ||
        plugin == NULL) return 0;
    int ok = 0;
    IONVMeSMARTInterface **smart = NULL;
    HRESULT hr = (*plugin)->QueryInterface(plugin, CFUUIDGetUUIDBytes(kIONVMeSMARTInterfaceID), (LPVOID *)&smart);
    if (hr == S_OK && smart != NULL) {
        memset(out, 0, sizeof(*out));
        if ((*smart)->SMARTReadData(smart, out) == kIOReturnSuccess) ok = 1;
        (*smart)->Release(smart);
    }
    IODestroyPlugInInterface(plugin);
    return ok;
}

// NVMe SMART temperature is reported in Kelvin (some bridges report Celsius).
static int prism_smart_nvme_temperature(io_object_t svc, double *out_c) {
    NVMeSMARTData data;
    if (!prism_smart_nvme_read(svc, &data)) return 0;
    double c = -1.0;
    if (data.TEMPERATURE >= 273 && data.TEMPERATURE <= 400) c = (double)data.TEMPERATURE - 273.0;
    else if (data.TEMPERATURE >= 5 && data.TEMPERATURE <= 100) c = (double)data.TEMPERATURE;
    if (c < 0.0 || c > 125.0) return 0;
    *out_c = c;
    return 1;
}

static void prism_drive_display_name(const char *vendor, const char *product, const char *fallback, char *out, size_t cap) {
    if (out == NULL || cap == 0) return;
    out[0] = '\0';
    if (vendor != NULL && vendor[0] != '\0' && product != NULL && product[0] != '\0') {
        size_t vl = strlen(vendor);
        if (strncasecmp(product, vendor, vl) == 0) snprintf(out, cap, "%s", product);
        else snprintf(out, cap, "%s %s", vendor, product);
    } else if (product != NULL && product[0] != '\0') {
        snprintf(out, cap, "%s", product);
    } else if (vendor != NULL && vendor[0] != '\0') {
        snprintf(out, cap, "%s", vendor);
    } else {
        snprintf(out, cap, "%s", fallback != NULL ? fallback : "SSD");
    }
}

// NVMe Data Units Read/Written count 512-byte sectors in thousands.
static uint64_t prism_nvme_units_to_bytes(const uint64_t units[2]) {
    if (units[1] != 0) return UINT64_MAX;
    __uint128_t bytes = (__uint128_t)units[0] * 512000ULL;
    return bytes > UINT64_MAX ? UINT64_MAX : (uint64_t)bytes;
}

typedef struct {
    char name[64];
    int32_t internal;
    int32_t used_pct;
    int32_t spare;
    int32_t spare_threshold;
    int32_t critical;
    uint64_t written;
    uint64_t read_bytes;
} PrismNvmeHealthRow;

static int prism_nvme_health_cmp(const void *a, const void *b) {
    const PrismNvmeHealthRow *x = (const PrismNvmeHealthRow *)a;
    const PrismNvmeHealthRow *y = (const PrismNvmeHealthRow *)b;
    if (x->internal != y->internal) return x->internal > y->internal ? -1 : 1;
    return strcmp(x->name, y->name);
}

// NVMe wear/health (Percentage Used, Data Units Read/Written, Available Spare,
// Critical Warning) for internal and external NVMe SSDs. Fixed strides: names
// 64 bytes; one int32/u64 slot per drive. Returns the number of drives written.
int32_t prism_nvme_health(char *names, int32_t *internal, int32_t *used_pct, int32_t *spare,
                          int32_t *spare_threshold, int32_t *critical, uint64_t *written,
                          uint64_t *read_bytes, int32_t max) {
    if (names == NULL || internal == NULL || used_pct == NULL || spare == NULL ||
        spare_threshold == NULL || critical == NULL || written == NULL || read_bytes == NULL || max <= 0) return -1;
    if (max > 8) max = 8;
    PrismNvmeHealthRow rows[8];
    int count = 0;
    io_iterator_t it = 0;
    if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOBlockStorageDevice"), &it) != KERN_SUCCESS) return 0;
    io_object_t svc;
    while ((svc = IOIteratorNext(it)) != 0) {
        if (count >= max) { IOObjectRelease(svc); continue; }
        CFMutableDictionaryRef props = NULL;
        if (IORegistryEntryCreateCFProperties(svc, &props, kCFAllocatorDefault, 0) == KERN_SUCCESS && props != NULL) {
            char medium[32], location[32], product[64], vendor[64];
            prism_drive_char(props, CFSTR("Device Characteristics"), CFSTR("Medium Type"), medium, sizeof(medium));
            prism_drive_char(props, CFSTR("Protocol Characteristics"), CFSTR("Physical Interconnect Location"), location, sizeof(location));
            prism_drive_char(props, CFSTR("Device Characteristics"), CFSTR("Product Name"), product, sizeof(product));
            prism_drive_char(props, CFSTR("Device Characteristics"), CFSTR("Vendor Name"), vendor, sizeof(vendor));
            CFTypeRef nvme_ref = CFDictionaryGetValue(props, CFSTR("NVMe SMART Capable"));
            int nvme_capable = nvme_ref != NULL && CFGetTypeID(nvme_ref) == CFBooleanGetTypeID() && CFBooleanGetValue((CFBooleanRef)nvme_ref);
            int nvme_medium_ok = strcmp(medium, "Solid State") == 0 || medium[0] == '\0';
            if (nvme_medium_ok && nvme_capable) {
                NVMeSMARTData data;
                if (prism_smart_nvme_read(svc, &data)) {
                    PrismNvmeHealthRow *r = &rows[count];
                    memset(r, 0, sizeof(*r));
                    prism_drive_display_name(vendor, product, "NVMe SSD", r->name, sizeof(r->name));
                    r->internal = strcmp(location, "Internal") == 0 ? 1 : 0;
                    r->used_pct = (int32_t)data.PERCENTAGE_USED;
                    r->spare = (int32_t)data.AVAILABLE_SPARE;
                    r->spare_threshold = (int32_t)data.AVAILABLE_SPARE_THRESHOLD;
                    r->critical = (int32_t)data.CRITICAL_WARNING;
                    r->written = prism_nvme_units_to_bytes(data.DATA_UNITS_WRITTEN);
                    r->read_bytes = prism_nvme_units_to_bytes(data.DATA_UNITS_READ);
                    ++count;
                }
            }
            CFRelease(props);
        }
        IOObjectRelease(svc);
    }
    IOObjectRelease(it);
    qsort(rows, (size_t)count, sizeof(rows[0]), prism_nvme_health_cmp);
    for (int i = 0; i < count; i++) {
        memset(names + (size_t)i * 64u, 0, 64);
        strncpy(names + (size_t)i * 64u, rows[i].name, 63);
        internal[i] = rows[i].internal;
        used_pct[i] = rows[i].used_pct;
        spare[i] = rows[i].spare;
        spare_threshold[i] = rows[i].spare_threshold;
        critical[i] = rows[i].critical;
        written[i] = rows[i].written;
        read_bytes[i] = rows[i].read_bytes;
    }
    return (int32_t)count;
}

typedef struct {
    char name[64];
    float celsius;
} PrismDriveTempRow;

static int prism_drive_temp_cmp(const void *a, const void *b) {
    return strcmp(((const PrismDriveTempRow *)a)->name, ((const PrismDriveTempRow *)b)->name);
}

// SMART temperatures for external solid-state drives (SMART-capable ATA/USB
// bridges and external NVMe). Uses the public IOKit SMART plugin interfaces,
// in-process and without subprocesses. names stride 64 bytes.
int32_t prism_disk_temps(char *names, float *temps, int32_t max) {
    if (names == NULL || temps == NULL || max <= 0) return -1;
    if (max > 8) max = 8;
    PrismDriveTempRow rows[8];
    int count = 0;
    io_iterator_t it = 0;
    if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOBlockStorageDevice"), &it) != KERN_SUCCESS) return 0;
    io_object_t svc;
    while ((svc = IOIteratorNext(it)) != 0) {
        if (count >= max) { IOObjectRelease(svc); continue; }
        CFMutableDictionaryRef props = NULL;
        if (IORegistryEntryCreateCFProperties(svc, &props, kCFAllocatorDefault, 0) == KERN_SUCCESS && props != NULL) {
            char medium[32], location[32], product[64], vendor[64];
            prism_drive_char(props, CFSTR("Device Characteristics"), CFSTR("Medium Type"), medium, sizeof(medium));
            prism_drive_char(props, CFSTR("Protocol Characteristics"), CFSTR("Physical Interconnect Location"), location, sizeof(location));
            prism_drive_char(props, CFSTR("Device Characteristics"), CFSTR("Product Name"), product, sizeof(product));
            prism_drive_char(props, CFSTR("Device Characteristics"), CFSTR("Vendor Name"), vendor, sizeof(vendor));
            int medium_ok = strcmp(medium, "Solid State") == 0 || medium[0] == '\0';
            if (strcmp(location, "External") == 0 && medium_ok) {
                CFTypeRef ata_ref = CFDictionaryGetValue(props, CFSTR("SMART Capable"));
                CFTypeRef nvme_ref = CFDictionaryGetValue(props, CFSTR("NVMe SMART Capable"));
                int ata_capable = ata_ref != NULL && CFGetTypeID(ata_ref) == CFBooleanGetTypeID() && CFBooleanGetValue((CFBooleanRef)ata_ref);
                int nvme_capable = nvme_ref != NULL && CFGetTypeID(nvme_ref) == CFBooleanGetTypeID() && CFBooleanGetValue((CFBooleanRef)nvme_ref);
                double temp = -1.0;
                int got = 0;
                if (ata_capable) got = prism_smart_ata_temperature(svc, &temp);
                if (!got && nvme_capable) got = prism_smart_nvme_temperature(svc, &temp);
                if (got && temp > -100.0 && temp < 130.0) {
                    PrismDriveTempRow *r = &rows[count];
                    memset(r, 0, sizeof(*r));
                    if (vendor[0] != '\0' && product[0] != '\0') {
                        size_t vl = strlen(vendor);
                        if (strncasecmp(product, vendor, vl) == 0) snprintf(r->name, sizeof(r->name), "%s", product);
                        else snprintf(r->name, sizeof(r->name), "%s %s", vendor, product);
                    } else if (product[0] != '\0') {
                        snprintf(r->name, sizeof(r->name), "%s", product);
                    } else if (vendor[0] != '\0') {
                        snprintf(r->name, sizeof(r->name), "%s", vendor);
                    } else {
                        snprintf(r->name, sizeof(r->name), "External SSD");
                    }
                    r->celsius = (float)temp;
                    ++count;
                }
            }
            CFRelease(props);
        }
        IOObjectRelease(svc);
    }
    IOObjectRelease(it);
    qsort(rows, (size_t)count, sizeof(rows[0]), prism_drive_temp_cmp);
    for (int i = 0; i < count; i++) {
        memset(names + (size_t)i * 64u, 0, 64);
        strncpy(names + (size_t)i * 64u, rows[i].name, 63);
        temps[i] = rows[i].celsius;
    }
    return (int32_t)count;
}

static io_object_t prism_gpu_service = 0;
static char prism_gpu_name[128];
static char prism_gpu_metal[64];
static int32_t prism_gpu_cores = 0;

static void prism_gpu_forget(void) {
    if (prism_gpu_service != 0) {
        IOObjectRelease(prism_gpu_service);
        prism_gpu_service = 0;
    }
    prism_gpu_name[0] = '\0';
    prism_gpu_metal[0] = '\0';
    prism_gpu_cores = 0;
}

static int prism_gpu_scan(void) {
    io_iterator_t it = 0;
    if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &it) != KERN_SUCCESS) return -1;
    io_object_t svc;
    int found = 0;
    while ((svc = IOIteratorNext(it)) != 0) {
        if (!found) {
            CFTypeRef stats = IORegistryEntryCreateCFProperty(svc, CFSTR("PerformanceStatistics"), kCFAllocatorDefault, 0);
            if (stats != NULL && CFGetTypeID(stats) == CFDictionaryGetTypeID()) {
                prism_gpu_service = svc; // keep the retained handle for later samples
                found = 1;
                CFTypeRef model = IORegistryEntryCreateCFProperty(svc, CFSTR("model"), kCFAllocatorDefault, 0);
                if (model != NULL) {
                    prism_copy_cfstring((CFStringRef)model, prism_gpu_name, sizeof(prism_gpu_name));
                    CFRelease(model);
                }
                CFTypeRef metal = IORegistryEntryCreateCFProperty(svc, CFSTR("MetalPluginName"), kCFAllocatorDefault, 0);
                if (metal != NULL) {
                    prism_copy_cfstring((CFStringRef)metal, prism_gpu_metal, sizeof(prism_gpu_metal));
                    CFRelease(metal);
                }
                CFTypeRef gc = IORegistryEntryCreateCFProperty(svc, CFSTR("gpu-core-count"), kCFAllocatorDefault, 0);
                if (gc != NULL) {
                    int64_t cv = 0;
                    if (CFGetTypeID(gc) == CFNumberGetTypeID() && CFNumberGetValue((CFNumberRef)gc, kCFNumberSInt64Type, &cv)) prism_gpu_cores = (int32_t)cv;
                    CFRelease(gc);
                }
                if (prism_gpu_cores == 0) {
                    CFTypeRef gc2 = CFDictionaryGetValue((CFDictionaryRef)stats, CFSTR("gpu-core-count"));
                    if (gc2 != NULL && CFGetTypeID(gc2) == CFNumberGetTypeID()) {
                        int64_t cv = 0;
                        if (CFNumberGetValue((CFNumberRef)gc2, kCFNumberSInt64Type, &cv)) prism_gpu_cores = (int32_t)cv;
                    }
                }
            }
            if (stats != NULL) CFRelease(stats);
            if (!found) IOObjectRelease(svc);
        } else {
            IOObjectRelease(svc);
        }
    }
    IOObjectRelease(it);
    if (found && prism_gpu_name[0] == '\0') {
        size_t len = sizeof(prism_gpu_name);
        if (sysctlbyname("machdep.cpu.brand_string", prism_gpu_name, &len, NULL, 0) != 0) prism_gpu_name[0] = '\0';
    }
    return found ? 0 : -1;
}

int prism_gpu_info(PrismGpuInfo *out) {
    if (out == NULL) return -1;
    memset(out, 0, sizeof(*out));
    if (prism_gpu_service == 0 && prism_gpu_scan() != 0) return -1;
    CFTypeRef stats = IORegistryEntryCreateCFProperty(prism_gpu_service, CFSTR("PerformanceStatistics"), kCFAllocatorDefault, 0);
    if (stats == NULL || CFGetTypeID(stats) != CFDictionaryGetTypeID()) {
        if (stats != NULL) CFRelease(stats);
        prism_gpu_forget();
        return -1;
    }
    CFDictionaryRef d = (CFDictionaryRef)stats;
    int v = 0;
    if (prism_cf_int(d, CFSTR("Device Utilization %"), &v)) out->device_util = v;
    if (prism_cf_int(d, CFSTR("Renderer Utilization %"), &v)) out->renderer_util = v;
    if (prism_cf_int(d, CFSTR("Tiler Utilization %"), &v)) out->tiler_util = v;
    int64_t big = 0;
    CFTypeRef mi = CFDictionaryGetValue(d, CFSTR("In use system memory"));
    if (mi != NULL && CFGetTypeID(mi) == CFNumberGetTypeID() && CFNumberGetValue((CFNumberRef)mi, kCFNumberSInt64Type, &big) && big > 0) out->mem_in_use = (uint64_t)big;
    CFTypeRef ma = CFDictionaryGetValue(d, CFSTR("Alloc system memory"));
    if (ma != NULL && CFGetTypeID(ma) == CFNumberGetTypeID() && CFNumberGetValue((CFNumberRef)ma, kCFNumberSInt64Type, &big) && big > 0) out->mem_allocated = (uint64_t)big;
    CFRelease(stats);
    out->available = 1;
    out->cores = prism_gpu_cores;
    snprintf(out->name, sizeof(out->name), "%s", prism_gpu_name);
    snprintf(out->metal, sizeof(out->metal), "%s", prism_gpu_metal);
    return 0;
}

// Looks up an integer at the top level or inside AppleSmartBattery's nested
// BatteryData dictionary (macOS 27 moved DesignCapacity and the charge
// capacities there).
static int prism_battery_int(CFDictionaryRef props, CFStringRef key, int *out) {
    if (prism_cf_int(props, key, out)) return 1;
    CFTypeRef bd = CFDictionaryGetValue(props, CFSTR("BatteryData"));
    if (bd != NULL && CFGetTypeID(bd) == CFDictionaryGetTypeID()) {
        return prism_cf_int((CFDictionaryRef)bd, key, out);
    }
    return 0;
}

static void prism_battery_trim(char *s) {
    if (s == NULL) return;
    size_t len = strlen(s);
    while (len > 0 && (s[len - 1] == ' ' || s[len - 1] == '\t' || s[len - 1] == '\n' || s[len - 1] == '\r')) {
        s[--len] = '\0';
    }
    size_t start = 0;
    while (s[start] == ' ' || s[start] == '\t' || s[start] == '\n' || s[start] == '\r') ++start;
    if (start > 0) memmove(s, s + start, len - start + 1);
}

static CFTypeRef prism_battery_value(CFDictionaryRef props, CFStringRef key) {
    CFTypeRef v = CFDictionaryGetValue(props, key);
    if (v != NULL) return v;
    CFTypeRef bd = CFDictionaryGetValue(props, CFSTR("BatteryData"));
    if (bd != NULL && CFGetTypeID(bd) == CFDictionaryGetTypeID()) {
        return CFDictionaryGetValue((CFDictionaryRef)bd, key);
    }
    return NULL;
}

static void prism_battery_lookup_string(CFDictionaryRef props, CFStringRef key, char *out, size_t cap) {
    if (out == NULL || cap == 0) return;
    out[0] = '\0';
    CFTypeRef v = prism_battery_value(props, key);
    if (v != NULL && CFGetTypeID(v) == CFStringGetTypeID()) {
        prism_copy_cfstring((CFStringRef)v, out, cap);
        prism_battery_trim(out);
    }
}

static int prism_battery_lookup_number(CFDictionaryRef props, CFStringRef key, int64_t *out) {
    CFTypeRef v = prism_battery_value(props, key);
    if (v == NULL || CFGetTypeID(v) != CFNumberGetTypeID()) return 0;
    int64_t n = 0;
    if (!CFNumberGetValue((CFNumberRef)v, kCFNumberSInt64Type, &n)) return 0;
    *out = n;
    return 1;
}

static int prism_battery_signed_amp(CFDictionaryRef props, CFStringRef key, int *out) {
    int64_t n = 0;
    if (!prism_battery_lookup_number(props, key, &n)) return 0;
    uint32_t low = (uint32_t)((uint64_t)n & 0xFFFFFFFFu);
    *out = (int32_t)low;
    return 1;
}

static void prism_battery_lookup_date(CFDictionaryRef props, char *out, size_t cap) {
    if (out == NULL || cap == 0) return;
    out[0] = '\0';
    static const CFStringRef keys[2] = { CFSTR("ManufactureDate"), CFSTR("Date of Manufacture") };
    for (int i = 0; i < 2 && out[0] == '\0'; ++i) {
        CFTypeRef v = prism_battery_value(props, keys[i]);
        if (v == NULL) continue;
        if (CFGetTypeID(v) == CFStringGetTypeID()) {
            prism_copy_cfstring((CFStringRef)v, out, cap);
            prism_battery_trim(out);
            continue;
        }
        if (CFGetTypeID(v) != CFNumberGetTypeID()) continue;
        int64_t n = 0;
        if (!CFNumberGetValue((CFNumberRef)v, kCFNumberSInt64Type, &n)) continue;
        int year = 0, month = 0, day = 0;
        if (n >= 19800101 && n <= 22001231) {
            year = (int)(n / 10000);
            month = (int)((n / 100) % 100);
            day = (int)(n % 100);
        } else if (n >= 900000000LL && n <= 2500000000LL) {
            time_t t = (time_t)n;
            struct tm tmv;
            if (gmtime_r(&t, &tmv) != NULL) {
                year = tmv.tm_year + 1900;
                month = tmv.tm_mon + 1;
                day = tmv.tm_mday;
            }
        } else if (n > 0 && n < 65536) {
            year = (int)((n >> 9) & 0x7F) + 1980;
            month = (int)((n >> 5) & 0x0F);
            day = (int)(n & 0x1F);
        }
        if (year >= 1990 && year <= 2100 && month >= 1 && month <= 12 && day >= 1 && day <= 31) {
            snprintf(out, cap, "%04d-%02d-%02d", year, month, day);
        }
    }
}

static CFDictionaryRef prism_battery_adapter_dict(CFDictionaryRef props) {
    CFTypeRef d = CFDictionaryGetValue(props, CFSTR("AdapterDetails"));
    if (d != NULL && CFGetTypeID(d) == CFDictionaryGetTypeID()) return (CFDictionaryRef)d;
    CFTypeRef arr = CFDictionaryGetValue(props, CFSTR("AppleRawAdapterDetails"));
    if (arr != NULL && CFGetTypeID(arr) == CFArrayGetTypeID() && CFArrayGetCount(arr) > 0) {
        CFIndex idx = 0;
        int best = 0;
        if (prism_cf_int(props, CFSTR("BestAdapterIndex"), &best) && best >= 0 && best < CFArrayGetCount(arr)) idx = best;
        CFTypeRef item = CFArrayGetValueAtIndex(arr, idx);
        if (item != NULL && CFGetTypeID(item) == CFDictionaryGetTypeID()) return (CFDictionaryRef)item;
    }
    return NULL;
}

// macOS 27 moved battery temperature into the BatteryData of the
// AppleSmartBatteryPack child entry (hundredths of a degree Celsius).
static int prism_battery_pack_temp(void) {
    int temp = -10000;
    io_service_t pack = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBatteryPack"));
    if (pack == 0) return temp;
    CFMutableDictionaryRef props = NULL;
    if (IORegistryEntryCreateCFProperties(pack, &props, kCFAllocatorDefault, 0) == KERN_SUCCESS && props != NULL) {
        int v = 0;
        if ((prism_battery_int(props, CFSTR("Temperature"), &v) || prism_battery_int(props, CFSTR("VirtualTemperature"), &v)) &&
            v >= 500 && v <= 10000) {
            temp = v;
        }
        CFRelease(props);
    }
    IOObjectRelease(pack);
    return temp;
}

// Cycles, health, power and capacity from AppleSmartBattery, when the platform
// exposes it. Health prefers the compensated full-charge capacity used by
// macOS and falls back through older capacity keys.
static void prism_battery_smart(PrismBatteryInfo *out) {
    out->cycle_count = -1;
    out->health_percent = -1;
    out->power_mw = 0;
    out->temperature_c_x100 = -10000;
    out->design_mah = 0;
    out->full_mah = 0;
    out->charge_mah = 0;
    out->voltage_mv = 0;
    out->amperage_ma = 0;
    out->design_cycles = 0;
    out->adapter_watts = 0;
    out->adapter_voltage_mv = 0;
    out->adapter_current_ma = 0;
    out->serial[0] = '\0';
    out->manufacture_date[0] = '\0';
    out->controller[0] = '\0';
    out->adapter_name[0] = '\0';
    io_service_t svc = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"));
    if (svc == 0) return;
    CFMutableDictionaryRef props = NULL;
    if (IORegistryEntryCreateCFProperties(svc, &props, kCFAllocatorDefault, 0) == KERN_SUCCESS && props != NULL) {
        prism_battery_lookup_string(props, CFSTR("DeviceName"), out->controller, sizeof(out->controller));
        prism_battery_lookup_string(props, CFSTR("Serial"), out->serial, sizeof(out->serial));
        if (out->serial[0] == '\0') prism_battery_lookup_string(props, CFSTR("BatterySerialNumber"), out->serial, sizeof(out->serial));
        prism_battery_lookup_date(props, out->manufacture_date, sizeof(out->manufacture_date));
        int design_cycles = 0;
        if ((prism_battery_int(props, CFSTR("DesignCycleCount9C"), &design_cycles) ||
             prism_battery_int(props, CFSTR("DesignCycleCount70"), &design_cycles)) &&
            design_cycles > 0 && design_cycles < 100000) {
            out->design_cycles = design_cycles;
        }
        int cur_mah = 0;
        if (prism_battery_int(props, CFSTR("AppleRawCurrentCapacity"), &cur_mah) && cur_mah > 0 && cur_mah < 100000) {
            out->charge_mah = cur_mah;
        } else if (prism_battery_int(props, CFSTR("RemainingCapacity"), &cur_mah) && cur_mah > 0 && cur_mah < 100000) {
            out->charge_mah = cur_mah;
        }
        CFDictionaryRef adapter = prism_battery_adapter_dict(props);
        if (adapter != NULL) {
            int watts = 0, adapter_v = 0, adapter_a = 0;
            if (prism_cf_int(adapter, CFSTR("Watts"), &watts) && watts > 0 && watts < 1000) out->adapter_watts = watts;
            if (prism_cf_int(adapter, CFSTR("AdapterVoltage"), &adapter_v) && adapter_v > 0 && adapter_v < 100000) out->adapter_voltage_mv = adapter_v;
            if (prism_cf_int(adapter, CFSTR("Current"), &adapter_a) && adapter_a > 0 && adapter_a < 100000) out->adapter_current_ma = adapter_a;
            const CFStringRef name_keys[3] = { CFSTR("Name"), CFSTR("Description"), CFSTR("Model") };
            for (int i = 0; i < 3 && out->adapter_name[0] == '\0'; i++) {
                CFTypeRef nv = CFDictionaryGetValue(adapter, name_keys[i]);
                if (nv != NULL && CFGetTypeID(nv) == CFStringGetTypeID()) {
                    prism_copy_cfstring((CFStringRef)nv, out->adapter_name, sizeof(out->adapter_name));
                    prism_battery_trim(out->adapter_name);
                }
            }
        }
        int cycles = -1;
        if (prism_battery_int(props, CFSTR("CycleCount"), &cycles)) out->cycle_count = cycles;
        int design = 0;
        if (prism_battery_int(props, CFSTR("DesignCapacity"), &design) && design > 0) out->design_mah = design;
        int full = 0;
        const CFStringRef fullKeys[4] = { CFSTR("FccComp1"), CFSTR("NominalChargeCapacity"), CFSTR("AppleRawMaxCapacity"), CFSTR("FullChargeCapacity") };
        for (int i = 0; i < 4 && full <= 0; i++) {
            int v = 0;
            if (prism_battery_int(props, fullKeys[i], &v) && v > 0) full = v;
        }
        if (full > 0) out->full_mah = full;
        if (out->design_mah > 0 && out->full_mah > 0) {
            int pct = (int)(((int64_t)out->full_mah * 100 + out->design_mah / 2) / out->design_mah);
            if (pct > 100) pct = 100;
            if (pct > 0) out->health_percent = pct;
        }
        int voltage = 0, amp = 0, instant = 0, amperage = 0;
        prism_battery_int(props, CFSTR("Voltage"), &voltage);
        int have_instant = prism_battery_signed_amp(props, CFSTR("InstantAmperage"), &instant);
        int have_amp = prism_battery_signed_amp(props, CFSTR("Amperage"), &amperage);
        if (have_instant && instant != 0) amp = instant;
        else if (have_amp) amp = amperage;
        if (amp <= -100000 || amp >= 100000) amp = 0;
        if (voltage > 0 && voltage < 30000) out->voltage_mv = voltage;
        out->amperage_ma = amp;
        if (voltage > 0 && amp != 0) {
            int64_t mw = ((int64_t)voltage * (int64_t)amp) / 1000;
            if (mw > -200000 && mw < 200000) out->power_mw = (int32_t)mw;
        }
        int temp = -10000;
        int v = 0;
        if (prism_battery_int(props, CFSTR("Temperature"), &v) && v >= 500 && v <= 10000) temp = v;
        if (temp == -10000) temp = prism_battery_pack_temp();
        out->temperature_c_x100 = temp;
        CFRelease(props);
    }
    IOObjectRelease(svc);
}

int prism_battery_info(PrismBatteryInfo *out) {
    if (out == NULL) return -1;
    memset(out, 0, sizeof(*out));
    out->minutes_remaining = -1;
    out->cycle_count = -1;
    out->health_percent = -1;
    out->temperature_c_x100 = -10000;
    snprintf(out->source, sizeof(out->source), "AC Power");
    CFTypeRef blob = IOPSCopyPowerSourcesInfo();
    if (blob == NULL) return -1;
    CFArrayRef list = IOPSCopyPowerSourcesList(blob);
    int found = 0;
    if (list != NULL) {
        CFIndex count = CFArrayGetCount(list);
        for (CFIndex i = 0; i < count && !found; ++i) {
            CFTypeRef ps = CFArrayGetValueAtIndex(list, i);
            CFDictionaryRef d = IOPSGetPowerSourceDescription(blob, ps);
            if (d == NULL) continue;
            CFTypeRef type = CFDictionaryGetValue(d, CFSTR(kIOPSTypeKey));
            if (type == NULL || CFGetTypeID(type) != CFStringGetTypeID()) continue;
            if (!CFEqual(type, CFSTR(kIOPSInternalBatteryType))) continue;
            int cur = 0, max = 0, chg = 0, present = 1, tte = -1, ttf = -1;
            prism_cf_int(d, CFSTR(kIOPSCurrentCapacityKey), &cur);
            prism_cf_int(d, CFSTR(kIOPSMaxCapacityKey), &max);
            prism_cf_bool(d, CFSTR(kIOPSIsChargingKey), &chg);
            prism_cf_bool(d, CFSTR(kIOPSIsPresentKey), &present);
            if (!present) continue;
            out->present = 1;
            out->percent = max > 0 ? (int)(((int64_t)cur * 100 + max / 2) / max) : cur;
            out->charging = chg;
            CFTypeRef st = CFDictionaryGetValue(d, CFSTR(kIOPSPowerSourceStateKey));
            if (st != NULL && CFGetTypeID(st) == CFStringGetTypeID() && CFEqual(st, CFSTR(kIOPSACPowerValue))) {
                out->on_ac = 1;
                snprintf(out->source, sizeof(out->source), "AC Power");
            } else {
                out->on_ac = 0;
                snprintf(out->source, sizeof(out->source), "Battery Power");
            }
            prism_cf_int(d, CFSTR(kIOPSTimeToEmptyKey), &tte);
            prism_cf_int(d, CFSTR(kIOPSTimeToFullChargeKey), &ttf);
            if (chg && ttf > 0) out->minutes_remaining = ttf;
            else if (!chg && !out->on_ac && tte > 0) out->minutes_remaining = tte;
            if (chg) snprintf(out->state, sizeof(out->state), "Charging");
            else if (out->on_ac && out->percent >= 100) snprintf(out->state, sizeof(out->state), "Charged");
            else if (out->on_ac) snprintf(out->state, sizeof(out->state), "AC attached");
            else snprintf(out->state, sizeof(out->state), "Discharging");
            CFTypeRef cond = CFDictionaryGetValue(d, CFSTR(kIOPSBatteryHealthConditionKey));
            if (cond != NULL && CFGetTypeID(cond) == CFStringGetTypeID()) {
                prism_copy_cfstring((CFStringRef)cond, out->condition, sizeof(out->condition));
                prism_battery_trim(out->condition);
            }
            CFTypeRef health = CFDictionaryGetValue(d, CFSTR(kIOPSBatteryHealthKey));
            if (health != NULL && CFGetTypeID(health) == CFStringGetTypeID()) {
                prism_copy_cfstring((CFStringRef)health, out->health_text, sizeof(out->health_text));
                prism_battery_trim(out->health_text);
            }
            prism_battery_smart(out);
            found = 1;
        }
        CFRelease(list);
    }
    CFRelease(blob);
    return found ? 0 : -1;
}

// USB/serial/network UPS devices exposed by macOS's built-in HID power-device
// support through IOPowerSources. These are the same devices shown in System
// Settings → Energy; no vendor driver or helper process is needed. Returns 0
// when a present UPS was described (first one wins), -1 otherwise.
int prism_ups_info(PrismUpsInfo *out) {
    if (out == NULL) return -1;
    memset(out, 0, sizeof(*out));
    out->percent = -1;
    out->minutes_remaining = -1;
    out->minutes_to_full = -1;
    CFTypeRef blob = IOPSCopyPowerSourcesInfo();
    if (blob == NULL) return -1;
    CFArrayRef list = IOPSCopyPowerSourcesList(blob);
    int found = 0;
    if (list != NULL) {
        CFIndex count = CFArrayGetCount(list);
        for (CFIndex i = 0; i < count && !found; ++i) {
            CFTypeRef ps = CFArrayGetValueAtIndex(list, i);
            CFDictionaryRef d = IOPSGetPowerSourceDescription(blob, ps);
            if (d == NULL) continue;
            CFTypeRef type = CFDictionaryGetValue(d, CFSTR(kIOPSTypeKey));
            if (type == NULL || CFGetTypeID(type) != CFStringGetTypeID()) continue;
            if (!CFEqual(type, CFSTR(kIOPSUPSType))) continue;
            int present = 1;
            prism_cf_truthy(d, CFSTR(kIOPSIsPresentKey), &present);
            if (!present) continue;
            int cur = -1, max = -1, chg = 0, tte = -1, ttf = -1, mv = 0, ma = 0;
            prism_cf_int(d, CFSTR(kIOPSCurrentCapacityKey), &cur);
            prism_cf_int(d, CFSTR(kIOPSMaxCapacityKey), &max);
            if (cur >= 0 && max > 0) {
                int pct = (int)(((int64_t)cur * 100 + max / 2) / max);
                if (pct < 0) pct = 0;
                if (pct > 100) pct = 100;
                out->percent = pct;
            } else if (cur >= 0) {
                out->percent = cur > 100 ? 100 : cur;
            }
            prism_cf_truthy(d, CFSTR(kIOPSIsChargingKey), &chg);
            prism_cf_int(d, CFSTR(kIOPSTimeToEmptyKey), &tte);
            prism_cf_int(d, CFSTR(kIOPSTimeToFullChargeKey), &ttf);
            prism_cf_int(d, CFSTR(kIOPSVoltageKey), &mv);
            prism_cf_int(d, CFSTR(kIOPSCurrentKey), &ma);
            out->charging = chg;
            if (tte >= 0 && tte < 100000) out->minutes_remaining = tte;
            if (ttf >= 0 && ttf < 100000) out->minutes_to_full = ttf;
            if (mv > 0 && mv < 1000000) out->voltage_mv = mv;
            if (ma > 0 && ma < 1000000) out->current_ma = ma;
            CFTypeRef st = CFDictionaryGetValue(d, CFSTR(kIOPSPowerSourceStateKey));
            out->on_ac = (st != NULL && CFGetTypeID(st) == CFStringGetTypeID() &&
                          CFEqual(st, CFSTR(kIOPSACPowerValue))) ? 1 : 0;
            CFTypeRef name = CFDictionaryGetValue(d, CFSTR(kIOPSNameKey));
            prism_copy_cfstring(name, out->name, sizeof(out->name));
            for (size_t n = strlen(out->name); n > 0 && (out->name[n - 1] == ' ' || out->name[n - 1] == '\t'); --n) {
                out->name[n - 1] = '\0';
            }
            if (out->name[0] == '\0') snprintf(out->name, sizeof(out->name), "UPS");
            CFTypeRef tr = CFDictionaryGetValue(d, CFSTR(kIOPSTransportTypeKey));
            prism_copy_cfstring(tr, out->transport, sizeof(out->transport));
            out->present = 1;
            found = 1;
        }
        CFRelease(list);
    }
    CFRelease(blob);
    return found ? 0 : -1;
}


// Bluetooth accessory batteries. Reads IOKit properties exposed by connected
// HID devices (Magic Keyboard/Mouse/Trackpad, headsets) and IOBluetoothDevice.
// Names are written with a fixed 96-byte stride; returns the device count.
int32_t prism_bluetooth_batteries(char *names, int32_t *battery, int32_t *kind, int32_t max) {
    if (names == NULL || battery == NULL || kind == NULL || max <= 0) return 0;
    if (max > 8) max = 8;
    int count = 0;
    const char *classes[2] = { "AppleDeviceManagementHIDEventService", "IOBluetoothDevice" };
    const char *batt_keys[6] = {
        "BatteryPercent", "BatteryPercentCombined", "BatteryPercentSingle",
        "BatteryPercentLeft", "BatteryPercentRight", "BatteryPercentCase"
    };
    for (int ci = 0; ci < 2 && count < max; ci++) {
        io_iterator_t it = 0;
        if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching(classes[ci]), &it) != KERN_SUCCESS) continue;
        io_object_t svc;
        while ((svc = IOIteratorNext(it)) != 0) {
            if (count >= max) { IOObjectRelease(svc); continue; }
            CFMutableDictionaryRef props = NULL;
            if (IORegistryEntryCreateCFProperties(svc, &props, kCFAllocatorDefault, 0) == KERN_SUCCESS && props != NULL) {
                CFTypeRef name_ref = CFDictionaryGetValue(props, CFSTR("Product"));
                if (name_ref == NULL) name_ref = CFDictionaryGetValue(props, CFSTR("Name"));
                if (name_ref != NULL && CFGetTypeID(name_ref) == CFStringGetTypeID()) {
                    char name[96];
                    name[0] = '\0';
                    prism_copy_cfstring((CFStringRef)name_ref, name, sizeof(name));
                    int batt = -1;
                    for (int k = 0; k < 6 && batt < 0; k++) {
                        // CFSTR needs a literal; look up with a static CFString.
                        CFStringRef key = CFStringCreateWithCString(kCFAllocatorDefault, batt_keys[k], kCFStringEncodingUTF8);
                        if (key != NULL) {
                            CFTypeRef bv = CFDictionaryGetValue(props, key);
                            CFRelease(key);
                            if (bv != NULL && CFGetTypeID(bv) == CFNumberGetTypeID()) {
                                int64_t n = 0;
                                if (CFNumberGetValue((CFNumberRef)bv, kCFNumberSInt64Type, &n) && n >= 0 && n <= 100) batt = (int)n;
                            }
                        }
                    }
                    if (name[0] != '\0' && batt >= 0) {
                        int dup = 0;
                        for (int j = 0; j < count; j++) {
                            if (strncmp(names + j * 96, name, 96) == 0) { dup = 1; break; }
                        }
                        if (!dup) {
                            memset(names + count * 96, 0, 96);
                            strncpy(names + count * 96, name, 95);
                            battery[count] = batt;
                            kind[count] = 0;
                            count += 1;
                        }
                    }
                }
                CFRelease(props);
            }
            IOObjectRelease(svc);
        }
        IOObjectRelease(it);
    }
    return count;
}
