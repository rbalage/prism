// In-process Apple Silicon power, clock and activity sampling via IOReport.
// This replaces the old bundled power helper CLI: no child process, no JSON pipe.
// Blood owns scheduling, fallback, history and display; this shim only wraps
// the private IOReport CoreFoundation API and returns plain floats.
//
// The macOS 27 CLPC report table and channel-selection approach are derived
// from macmon v0.13.0 (MIT, https://github.com/vladkens/macmon). See
// THIRD_PARTY_NOTICES.md for the license notice.
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOKitLib.h>
#include <sys/sysctl.h>
#include <time.h>
#include <dlfcn.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// Output slots for prism_power_sample().
#define PRISM_POWER_CPU_MW       0
#define PRISM_POWER_GPU_MW       1
#define PRISM_POWER_ANE_MW       2
#define PRISM_POWER_RAM_MW       3
#define PRISM_POWER_DCS_MW       4
#define PRISM_POWER_PACKAGE_MW   5
#define PRISM_POWER_E_FREQ_MHZ   6
#define PRISM_POWER_P_FREQ_MHZ   7
#define PRISM_POWER_GPU_FREQ_MHZ 8
#define PRISM_POWER_CPU_ACTIVE   9
#define PRISM_POWER_GPU_ACTIVE   10
#define PRISM_POWER_SLOTS        11

typedef CFDictionaryRef (*fn_CopyAllChannels)(uint64_t, uint64_t);
typedef void *(*fn_CreateSubscription)(CFAllocatorRef, CFMutableDictionaryRef, CFMutableDictionaryRef *, uint64_t, CFTypeRef);
typedef CFDictionaryRef (*fn_CreateSamples)(void *, CFMutableDictionaryRef, CFTypeRef);
typedef CFDictionaryRef (*fn_CreateSamplesDelta)(CFDictionaryRef, CFDictionaryRef, CFTypeRef);
typedef CFStringRef (*fn_ChannelGetGroup)(CFDictionaryRef);
typedef CFStringRef (*fn_ChannelGetSubGroup)(CFDictionaryRef);
typedef CFStringRef (*fn_ChannelGetChannelName)(CFDictionaryRef);
typedef CFStringRef (*fn_ChannelGetUnitLabel)(CFDictionaryRef);
typedef int64_t (*fn_SimpleGetIntegerValue)(CFDictionaryRef, int32_t);
typedef int32_t (*fn_StateGetCount)(CFDictionaryRef);
typedef CFStringRef (*fn_StateGetNameForIndex)(CFDictionaryRef, int32_t);
typedef int64_t (*fn_StateGetResidency)(CFDictionaryRef, int32_t);

static struct {
    int loaded;
    int available;
    void *lib;
    fn_CopyAllChannels copy_all_channels;
    fn_CreateSubscription create_subscription;
    fn_CreateSamples create_samples;
    fn_CreateSamplesDelta create_samples_delta;
    fn_ChannelGetGroup channel_get_group;
    fn_ChannelGetSubGroup channel_get_subgroup;
    fn_ChannelGetChannelName channel_get_channel_name;
    fn_ChannelGetUnitLabel channel_get_unit_label;
    fn_SimpleGetIntegerValue simple_get_integer_value;
    fn_StateGetCount state_get_count;
    fn_StateGetNameForIndex state_get_name_for_index;
    fn_StateGetResidency state_get_residency;
} g_ior;

static struct {
    void *subs;
    CFMutableDictionaryRef channels;
    CFDictionaryRef prev_sample;
    uint64_t prev_ns;
    int initialized;
    int cpu_tiers;
    int cpu_expected[4];
    int e_freq_count;
    int p_freq_count;
    int gpu_state_freq_count;
    float e_freqs[64];
    float p_freqs[64];
    float gpu_freqs[64];
} g_pwr;

static uint64_t now_ns(void) {
    struct timespec ts;
    if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0) return 0;
    return (uint64_t)ts.tv_sec * 1000000000ull + (uint64_t)ts.tv_nsec;
}

static void cf_cstr(CFStringRef s, char *out, size_t cap) {
    if (out == NULL || cap == 0) return;
    out[0] = '\0';
    if (s == NULL) return;
    if (!CFStringGetCString(s, out, (CFIndex)cap, kCFStringEncodingUTF8)) out[0] = '\0';
}

static int sysctl_u32(const char *name, uint32_t *out) {
    uint32_t v = 0;
    size_t len = sizeof(v);
    if (sysctlbyname(name, &v, &len, NULL, 0) != 0 || len != sizeof(v)) return -1;
    *out = v;
    return 0;
}

static int sysctl_str(const char *name, char *out, size_t cap) {
    if (out == NULL || cap == 0) return -1;
    out[0] = '\0';
    size_t len = cap;
    if (sysctlbyname(name, out, &len, NULL, 0) != 0) return -1;
    if (len == 0) return -1;
    out[cap - 1] = '\0';
    return 0;
}

static void trim_right(char *s) {
    size_t n = strlen(s);
    while (n > 0 && (s[n - 1] == ' ' || s[n - 1] == '\t' || s[n - 1] == '\n')) s[--n] = '\0';
}

// MARK: CLPC macOS 27 energy report table (macmon v0.13.0, MIT)

typedef struct {
    const char *bundle;
    uint32_t cpu, gpu, ane, ram, dcs, chip;
} PrismClpcKeys;

static const PrismClpcKeys kClpcKeys[] = {
    { "com.apple.driver.AppleT6000CLPCv3", 0x47479059u, 0x4519bf1eu, 0x9aaa17f8u, 0xd6ca0cfbu, 0x05cac729u, 0x3c7af4b5u },
    { "com.apple.driver.AppleT6002CLPC",   0xb501816bu, 0x9e2c3e8bu, 0x14d5a574u, 0x76704b08u, 0x2d7b7fb2u, 0xe16c1380u },
    { "com.apple.driver.AppleT6020CLPC",   0xe301cd75u, 0x8f34cc7au, 0x7415fb0fu, 0x26244bb6u, 0x5f31a20fu, 0x9877104cu },
    { "com.apple.driver.AppleT6022CLPC",   0x76f5fd21u, 0x90624499u, 0x3c097307u, 0xe8f2ddf9u, 0xfa865a91u, 0xef56ddf3u },
    { "com.apple.driver.AppleT6030CLPC",   0xbe03a01au, 0x472d6c9cu, 0xb8990c38u, 0x23809c0fu, 0xb5944c6au, 0xd9ac8450u },
    { "com.apple.driver.AppleT6031CLPC",   0xd81e0084u, 0x1085f98bu, 0x313a3be1u, 0x65ff699du, 0x10cb1f6au, 0xfc3fce99u },
    { "com.apple.driver.AppleT6032CLPC",   0xf4a21308u, 0x85e80513u, 0x63dc8e25u, 0x63dcaae5u, 0x8cc13c13u, 0xfaa8ecc3u },
    { "com.apple.driver.AppleT6041CLPC",   0x263cf1f0u, 0x22e4cf59u, 0x7849fb5cu, 0xfe932624u, 0x8fc8575cu, 0xf70848a3u },
    { "com.apple.driver.AppleT6050CLPC",   0xd3ab60bbu, 0x27cd4ce5u, 0x8c0f1c59u, 0xf3c81737u, 0x3d89affau, 0x958cfda5u },
    { "com.apple.driver.AppleT6050dCLPC",  0x18b3010eu, 0xedeca11au, 0x188bd883u, 0xa33196f9u, 0x0b3c717eu, 0x9ee79a95u },
    { "com.apple.driver.AppleT8103CLPCv3", 0x2cdd31f2u, 0x21becf42u, 0x0667fb81u, 0xc0c20839u, 0x31d3e1e7u, 0xd6858d06u },
    { "com.apple.driver.AppleT8112CLPC",   0xb5435137u, 0x638d9d52u, 0xea089c36u, 0x8b6e0faau, 0x9a6e145au, 0x824bcad4u },
    { "com.apple.driver.AppleT8122CLPC",   0x54b51c99u, 0xce2dd9dcu, 0x960afe2fu, 0x0b9641d3u, 0x0d802b66u, 0x9709cb31u },
    { "com.apple.driver.AppleT8132CLPC",   0x4a854d94u, 0x3b3e3b79u, 0x1ff4a9ecu, 0x9a44d225u, 0xe34048d2u, 0x6ab990d0u },
    { "com.apple.driver.AppleT8140CLPC",   0x9bf54436u, 0xef70589cu, 0x569d941bu, 0x035f5005u, 0x53442391u, 0x7f14616cu },
    { "com.apple.driver.AppleT8142CLPC",   0x43708744u, 0x6a010933u, 0xbc5efdf0u, 0xe13633aau, 0x2b8d7fecu, 0xa65ab9a8u },
    { "com.apple.driver.AppleT8152CLPC",   0x485d4bfcu, 0x11784654u, 0x9380c6bbu, 0xe17c13bfu, 0x4e80dc41u, 0xf6ed063bu },
};

static uint64_t clpc_report_id(uint32_t index, uint32_t key) {
    return ((uint64_t)index << 32) | (uint64_t)key;
}

static CFMutableDictionaryRef clpc_channel_dict(uint64_t driver, uint64_t id, const char *name, const char *unit) {
    // IOReportTypes.h: simple integer, power category, one element; energy in nJ/mJ.
    int64_t channel_type = 1LL | (2LL << 16) | (1LL << 32);
    int64_t unit_val = (3LL << 56) | ((strcmp(unit, "mJ") == 0 ? 124LL : 118LL) << 32);
    CFNumberRef id_num = CFNumberCreate(kCFAllocatorDefault, kCFNumberSInt64Type, &id);
    CFNumberRef type_num = CFNumberCreate(kCFAllocatorDefault, kCFNumberSInt64Type, &channel_type);
    CFStringRef name_str = CFStringCreateWithCString(kCFAllocatorDefault, name, kCFStringEncodingUTF8);
    CFMutableArrayRef legend = CFArrayCreateMutable(kCFAllocatorDefault, 0, &kCFTypeArrayCallBacks);
    CFArrayAppendValue(legend, id_num);
    CFArrayAppendValue(legend, type_num);
    CFArrayAppendValue(legend, name_str);

    CFNumberRef unit_num = CFNumberCreate(kCFAllocatorDefault, kCFNumberSInt64Type, &unit_val);
    CFMutableDictionaryRef info = CFDictionaryCreateMutable(kCFAllocatorDefault, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFDictionarySetValue(info, CFSTR("IOReportChannelUnit"), unit_num);

    int64_t drv = (int64_t)driver;
    CFNumberRef drv_num = CFNumberCreate(kCFAllocatorDefault, kCFNumberSInt64Type, &drv);
    CFMutableDictionaryRef channel = CFDictionaryCreateMutable(kCFAllocatorDefault, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFDictionarySetValue(channel, CFSTR("DriverID"), drv_num);
    CFDictionarySetValue(channel, CFSTR("DriverName"), CFSTR("AppleCLPC"));
    CFDictionarySetValue(channel, CFSTR("IOReportGroupName"), CFSTR("CLPC"));
    CFDictionarySetValue(channel, CFSTR("IOReportSubGroupName"), CFSTR("Energy Counters"));
    CFDictionarySetValue(channel, CFSTR("IOReportChannelInfo"), info);
    CFDictionarySetValue(channel, CFSTR("LegendChannel"), legend);

    CFRelease(id_num);
    CFRelease(type_num);
    CFRelease(name_str);
    CFRelease(legend);
    CFRelease(unit_num);
    CFRelease(info);
    CFRelease(drv_num);
    return channel;
}

static void add_clpc_channels(CFMutableArrayRef selected, int os_major) {
    if (os_major < 27) return;
    io_iterator_t iter = 0;
    CFMutableDictionaryRef matching = IOServiceMatching("AppleCLPC");
    if (matching == NULL) return;
    if (IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iter) != KERN_SUCCESS) return;
    io_object_t entry;
    while ((entry = IOIteratorNext(iter)) != 0) {
        uint64_t driver = 0;
        if (IORegistryEntryGetRegistryEntryID(entry, &driver) == KERN_SUCCESS) {
            CFTypeRef bundle_ref = IORegistryEntryCreateCFProperty(entry, CFSTR("CFBundleIdentifier"), kCFAllocatorDefault, 0);
            char bundle[160] = { 0 };
            if (bundle_ref != NULL && CFGetTypeID(bundle_ref) == CFStringGetTypeID()) {
                cf_cstr((CFStringRef)bundle_ref, bundle, sizeof(bundle));
            }
            if (bundle_ref != NULL) CFRelease(bundle_ref);
            const PrismClpcKeys *keys = NULL;
            for (size_t i = 0; i < sizeof(kClpcKeys) / sizeof(kClpcKeys[0]); i++) {
                if (strcmp(kClpcKeys[i].bundle, bundle) == 0) { keys = &kClpcKeys[i]; break; }
            }
            if (keys != NULL) {
                struct { uint64_t id; const char *name; } chans[6] = {
                    { clpc_report_id(16u, keys->cpu), "CPU Energy" },
                    { clpc_report_id(25u, keys->gpu), "GPU Energy" },
                    { clpc_report_id(24u, keys->ane), "ANE" },
                    { clpc_report_id(26u, keys->ram), "DRAM" },
                    { clpc_report_id(27u, keys->dcs), "DCS" },
                    { clpc_report_id(9u, keys->chip), "Package Energy" },
                };
                for (int c = 0; c < 6; c++) {
                    CFMutableDictionaryRef channel = clpc_channel_dict(driver, chans[c].id, chans[c].name, "nJ");
                    if (channel != NULL) {
                        CFArrayAppendValue(selected, channel);
                        CFRelease(channel);
                    }
                }
            }
        }
        IOObjectRelease(entry);
    }
    IOObjectRelease(iter);
}

static int load_ioreport(void) {
    if (g_ior.loaded) return g_ior.available;
    g_ior.loaded = 1;
    g_ior.lib = dlopen("/usr/lib/libIOReport.dylib", RTLD_LAZY | RTLD_LOCAL);
    if (g_ior.lib == NULL) return 0;
#define LOADFN(field, name) g_ior.field = dlsym(g_ior.lib, name); if (g_ior.field == NULL) return 0
    LOADFN(copy_all_channels, "IOReportCopyAllChannels");
    LOADFN(create_subscription, "IOReportCreateSubscription");
    LOADFN(create_samples, "IOReportCreateSamples");
    LOADFN(create_samples_delta, "IOReportCreateSamplesDelta");
    LOADFN(channel_get_group, "IOReportChannelGetGroup");
    LOADFN(channel_get_subgroup, "IOReportChannelGetSubGroup");
    LOADFN(channel_get_channel_name, "IOReportChannelGetChannelName");
    LOADFN(channel_get_unit_label, "IOReportChannelGetUnitLabel");
    LOADFN(simple_get_integer_value, "IOReportSimpleGetIntegerValue");
    LOADFN(state_get_count, "IOReportStateGetCount");
    LOADFN(state_get_name_for_index, "IOReportStateGetNameForIndex");
    LOADFN(state_get_residency, "IOReportStateGetResidency");
#undef LOADFN
    g_ior.available = 1;
    return 1;
}

static int is_legacy_channel(const char *group, const char *subgroup, const char *channel, const char *unit) {
    if (strcmp(group, "Energy Model") == 0) {
        if (strcmp(channel, "GPU Energy") == 0 || strcmp(channel, "Package Energy") == 0) return 1;
        size_t n = strlen(channel);
        if (n >= 10 && strcmp(channel + n - 10, "CPU Energy") == 0) return 1;
        return strncmp(channel, "ANE", 3) == 0 || strncmp(channel, "DRAM", 4) == 0 ||
               strncmp(channel, "DCS", 3) == 0 || strncmp(channel, "GPU SRAM", 8) == 0;
    }
    if (strcmp(group, "CPU Stats") == 0) return strcmp(subgroup, "CPU Core Performance States") == 0;
    if (strcmp(group, "GPU Stats") == 0) return strcmp(subgroup, "GPU Performance States") == 0;
    if (strcmp(group, "PMP") == 0 && strcmp(subgroup, "Energy Counters") == 0 &&
        (strncmp(channel, "ANE", 3) == 0 || strncmp(channel, "DRAM", 4) == 0 || strncmp(channel, "DCS", 3) == 0)) {
        return strcmp(unit, "mJ") == 0 || strcmp(unit, "uJ") == 0 || strcmp(unit, "nJ") == 0;
    }
    return 0;
}

// MARK: DVFS tables from AppleARMIODevice/pmgr

static void parse_cluster_order(CFDictionaryRef props, char *e_key, size_t e_cap, char *p_key, size_t p_cap) {
    e_key[0] = '\0'; p_key[0] = '\0';
    CFTypeRef data_ref = CFDictionaryGetValue(props, CFSTR("acc-clusters"));
    if (data_ref == NULL || CFGetTypeID(data_ref) != CFDataGetTypeID()) return;
    CFDataRef data = (CFDataRef)data_ref;
    CFIndex len = CFDataGetLength(data);
    if (len < 16) return;
    const uint8_t *bytes = CFDataGetBytePtr(data);
    int n = (int)(len / 8);
    int idx_low = -1, type_low = 256;
    int idx_high = -1, type_high = -1;
    for (int i = 0; i < n; i++) {
        uint8_t index = bytes[i * 8];
        uint8_t type = bytes[i * 8 + 1];
        if ((int)type < type_low) { type_low = type; idx_low = index; }
        if ((int)type > type_high) { type_high = type; idx_high = index; }
    }
    if (idx_low >= 0) snprintf(e_key, e_cap, "voltage-states%d-sram", idx_low);
    if (idx_high >= 0 && idx_high != idx_low) snprintf(p_key, p_cap, "voltage-states%d-sram", idx_high);
    else if (idx_low >= 0) snprintf(p_key, p_cap, "voltage-states%d-sram", idx_low);
}

static int read_dvfs(CFDictionaryRef props, const char *key, uint32_t scale, float *out, int max_out) {
    CFStringRef k = CFStringCreateWithCString(kCFAllocatorDefault, key, kCFStringEncodingUTF8);
    if (k == NULL) return 0;
    CFTypeRef val = CFDictionaryGetValue(props, k);
    CFRelease(k);
    if (val == NULL || CFGetTypeID(val) != CFDataGetTypeID()) return 0;
    CFDataRef data = (CFDataRef)val;
    CFIndex len = CFDataGetLength(data);
    if (len < 8) return 0;
    const uint8_t *bytes = CFDataGetBytePtr(data);
    int n = (int)(len / 8);
    if (n > max_out) n = max_out;
    for (int i = 0; i < n; i++) {
        uint32_t hz = (uint32_t)bytes[i * 8] | ((uint32_t)bytes[i * 8 + 1] << 8) |
                      ((uint32_t)bytes[i * 8 + 2] << 16) | ((uint32_t)bytes[i * 8 + 3] << 24);
        out[i] = (float)hz / (float)scale;
    }
    return n;
}

static void load_freq_tables(void) {
    g_pwr.e_freq_count = 0;
    g_pwr.p_freq_count = 0;
    g_pwr.gpu_state_freq_count = 0;
    g_pwr.cpu_tiers = 2;
    for (int i = 0; i < 4; i++) g_pwr.cpu_expected[i] = 0;

    uint32_t nperf = 2;
    if (sysctl_u32("hw.nperflevels", &nperf) == 0 && nperf >= 1 && nperf <= 4) g_pwr.cpu_tiers = (int)nperf;
    // perflevel0 is the highest-performance tier; reverse into lowest..highest order.
    for (int i = 0; i < g_pwr.cpu_tiers; i++) {
        char name[64];
        snprintf(name, sizeof(name), "hw.perflevel%d.physicalcpu", i);
        uint32_t cores = 0;
        if (sysctl_u32(name, &cores) != 0) {
            snprintf(name, sizeof(name), "hw.perflevel%d.logicalcpu", i);
            if (sysctl_u32(name, &cores) != 0) continue;
        }
        int tier = g_pwr.cpu_tiers - 1 - i;
        if (tier >= 0 && tier < 4) g_pwr.cpu_expected[tier] = (int)cores;
    }

    char brand[128] = { 0 };
    if (sysctl_str("machdep.cpu.brand_string", brand, sizeof(brand)) != 0) brand[0] = '\0';
    uint32_t cpu_scale = (strstr(brand, "M1") || strstr(brand, "M2") || strstr(brand, "M3") || strstr(brand, "A1")) ? 1000000u : 1000u;

    io_iterator_t iter = 0;
    CFMutableDictionaryRef matching = IOServiceMatching("AppleARMIODevice");
    if (matching != NULL && IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iter) == KERN_SUCCESS) {
        io_object_t entry;
        while ((entry = IOIteratorNext(iter)) != 0) {
            char node[64] = { 0 };
            if (IORegistryEntryGetName(entry, node) == KERN_SUCCESS &&
                (strcmp(node, "pmgr") == 0 || strcmp(node, "pmgr-child") == 0)) {
                CFMutableDictionaryRef props = NULL;
                if (IORegistryEntryCreateCFProperties(entry, &props, kCFAllocatorDefault, 0) == KERN_SUCCESS && props != NULL) {
                    char e_key[64], p_key[64];
                    parse_cluster_order(props, e_key, sizeof(e_key), p_key, sizeof(p_key));
                    if (g_pwr.e_freq_count == 0) {
                        g_pwr.e_freq_count = read_dvfs(props, "voltage-states1-sram", cpu_scale, g_pwr.e_freqs, 64);
                        if (g_pwr.e_freq_count == 0 && e_key[0]) {
                            g_pwr.e_freq_count = read_dvfs(props, e_key, cpu_scale, g_pwr.e_freqs, 64);
                        }
                    }
                    if (g_pwr.p_freq_count == 0) {
                        g_pwr.p_freq_count = read_dvfs(props, "voltage-states5-sram", cpu_scale, g_pwr.p_freqs, 64);
                        if (g_pwr.p_freq_count == 0 && p_key[0]) {
                            g_pwr.p_freq_count = read_dvfs(props, p_key, cpu_scale, g_pwr.p_freqs, 64);
                        }
                    }
                    if (g_pwr.gpu_state_freq_count == 0) {
                        g_pwr.gpu_state_freq_count = read_dvfs(props, "voltage-states9", 1000000u, g_pwr.gpu_freqs, 64);
                        if (g_pwr.gpu_state_freq_count == 0) {
                            g_pwr.gpu_state_freq_count = read_dvfs(props, "voltage-states9-sram", 1000000u, g_pwr.gpu_freqs, 64);
                        }
                    }
                    CFRelease(props);
                }
            }
            IOObjectRelease(entry);
        }
        IOObjectRelease(iter);
    }
}

// MARK: Sampling

static CFDictionaryRef raw_sample(void) {
    if (!g_ior.available || g_pwr.subs == NULL || g_pwr.channels == NULL) return NULL;
    return g_ior.create_samples(g_pwr.subs, g_pwr.channels, NULL);
}

static float energy_to_mw(int64_t raw, const char *unit, double seconds) {
    if (seconds <= 0.0 || !isfinite(seconds)) return -1.0f;
    double val = (double)raw / seconds;
    double mw = 0.0;
    if (strcmp(unit, "mJ") == 0) mw = val;                 // mJ/s = mW
    else if (strcmp(unit, "uJ") == 0) mw = val / 1000.0;
    else if (strcmp(unit, "nJ") == 0) mw = val / 1000000.0;
    else return -1.0f;
    if (!isfinite(mw)) return -1.0f;
    return (float)mw;
}

// Compute active frequency and active ratio from an IOReport state residency item.
static int calc_freq_states(CFDictionaryRef item, const float *freqs, int freq_n, float *out_freq, float *out_active) {
    if (freqs == NULL || freq_n <= 0 || item == NULL) return 0;
    int count = g_ior.state_get_count(item);
    if (count <= freq_n) return 0;
    int offset = -1;
    for (int i = 0; i < count; i++) {
        char name[64] = { 0 };
        cf_cstr(g_ior.state_get_name_for_index(item, i), name, sizeof(name));
        if (strcmp(name, "IDLE") != 0 && strcmp(name, "DOWN") != 0 && strcmp(name, "OFF") != 0) {
            offset = i;
            break;
        }
    }
    if (offset < 0 || offset + freq_n > count) return 0;
    double usage = 0.0, total = 0.0;
    for (int i = 0; i < count; i++) {
        int64_t r = g_ior.state_get_residency(item, i);
        if (r < 0) r = 0;
        total += (double)r;
    }
    for (int i = 0; i < freq_n; i++) {
        int64_t r = g_ior.state_get_residency(item, offset + i);
        if (r < 0) r = 0;
        usage += (double)r;
    }
    if (total <= 0.0) { *out_freq = 0.0f; *out_active = 0.0f; return 1; }
    double avg = 0.0;
    if (usage > 0.0) {
        for (int i = 0; i < freq_n; i++) {
            int64_t r = g_ior.state_get_residency(item, offset + i);
            if (r < 0) r = 0;
            avg += ((double)r / usage) * (double)freqs[i];
        }
    }
    *out_freq = (float)avg;
    *out_active = (float)(usage / total);
    return 1;
}

static void parse_sample(CFDictionaryRef delta, double seconds, float *out, int max_values, int *out_have_cpu, int *out_have_gpu) {
    for (int i = 0; i < max_values; i++) out[i] = -1.0f;
    *out_have_cpu = 0;
    *out_have_gpu = 0;
    if (delta == NULL) return;
    CFTypeRef arr_ref = CFDictionaryGetValue(delta, CFSTR("IOReportChannels"));
    if (arr_ref == NULL || CFGetTypeID(arr_ref) != CFArrayGetTypeID()) return;
    CFArrayRef arr = (CFArrayRef)arr_ref;
    CFIndex count = CFArrayGetCount(arr);

    float clpc_cpu = -1, clpc_gpu = -1, clpc_ane = -1, clpc_ram = -1, clpc_dcs = -1, clpc_chip = -1;
    float em_cpu = -1, em_gpu = -1, em_ane = -1, em_ram = -1, em_dcs = -1, em_chip = -1;
    float pmp_ane = -1, pmp_ram = -1, pmp_dcs = -1;
    int clpc_seen[6] = { 0 }, em_seen[6] = { 0 }, pmp_seen[6] = { 0 };

    double tier_sum_freq[4] = { 0, 0, 0, 0 };
    int tier_freq_cores[4] = { 0, 0, 0, 0 };
    double tier_active_sum[4] = { 0, 0, 0, 0 };
    int tier_active_cores[4] = { 0, 0, 0, 0 };
    int gpu_seen = 0;
    float gpu_freq = -1.0f, gpu_active = -1.0f;

    for (CFIndex i = 0; i < count; i++) {
        CFDictionaryRef item = (CFDictionaryRef)CFArrayGetValueAtIndex(arr, i);
        if (item == NULL) continue;
        char group[96] = { 0 }, subgroup[96] = { 0 }, channel[128] = { 0 }, unit[32] = { 0 };
        cf_cstr(g_ior.channel_get_group(item), group, sizeof(group));
        cf_cstr(g_ior.channel_get_subgroup(item), subgroup, sizeof(subgroup));
        cf_cstr(g_ior.channel_get_channel_name(item), channel, sizeof(channel));
        cf_cstr(g_ior.channel_get_unit_label(item), unit, sizeof(unit));
        trim_right(unit);

        if (strcmp(group, "CLPC") == 0 && strcmp(subgroup, "Energy Counters") == 0) {
            float mw = energy_to_mw(g_ior.simple_get_integer_value(item, 0), unit, seconds);
            if (mw >= 0.0f) {
                int slot = -1;
                if (strcmp(channel, "CPU Energy") == 0) { slot = 0; clpc_cpu = (clpc_cpu < 0 ? 0 : clpc_cpu) + mw; }
                else if (strcmp(channel, "GPU Energy") == 0) { slot = 1; clpc_gpu = (clpc_gpu < 0 ? 0 : clpc_gpu) + mw; }
                else if (strcmp(channel, "ANE") == 0) { slot = 2; clpc_ane = (clpc_ane < 0 ? 0 : clpc_ane) + mw; }
                else if (strcmp(channel, "DRAM") == 0) { slot = 3; clpc_ram = (clpc_ram < 0 ? 0 : clpc_ram) + mw; }
                else if (strcmp(channel, "DCS") == 0) { slot = 4; clpc_dcs = (clpc_dcs < 0 ? 0 : clpc_dcs) + mw; }
                else if (strcmp(channel, "Package Energy") == 0) { slot = 5; clpc_chip = (clpc_chip < 0 ? 0 : clpc_chip) + mw; }
                if (slot >= 0) clpc_seen[slot] = 1;
            }
            continue;
        }
        if (strcmp(group, "Energy Model") == 0) {
            float mw = energy_to_mw(g_ior.simple_get_integer_value(item, 0), unit, seconds);
            if (mw >= 0.0f) {
                int slot = -1;
                if (strcmp(channel, "GPU Energy") == 0) { slot = 1; em_gpu = (em_gpu < 0 ? 0 : em_gpu) + mw; }
                else if (strcmp(channel, "Package Energy") == 0) { slot = 5; em_chip = (em_chip < 0 ? 0 : em_chip) + mw; }
                else {
                    size_t n = strlen(channel);
                    if (n >= 10 && strcmp(channel + n - 10, "CPU Energy") == 0) { slot = 0; em_cpu = (em_cpu < 0 ? 0 : em_cpu) + mw; }
                    else if (strncmp(channel, "ANE", 3) == 0) { slot = 2; em_ane = (em_ane < 0 ? 0 : em_ane) + mw; }
                    else if (strncmp(channel, "DRAM", 4) == 0) { slot = 3; em_ram = (em_ram < 0 ? 0 : em_ram) + mw; }
                    else if (strncmp(channel, "DCS", 3) == 0) { slot = 4; em_dcs = (em_dcs < 0 ? 0 : em_dcs) + mw; }
                }
                if (slot >= 0) em_seen[slot] = 1;
            }
            continue;
        }
        if (strcmp(group, "PMP") == 0 && strcmp(subgroup, "Energy Counters") == 0) {
            float mw = energy_to_mw(g_ior.simple_get_integer_value(item, 0), unit, seconds);
            if (mw >= 0.0f) {
                if (strncmp(channel, "DRAM", 4) == 0) { pmp_ram = (pmp_ram < 0 ? 0 : pmp_ram) + mw; pmp_seen[3] = 1; }
                else if (strncmp(channel, "DCS", 3) == 0) { pmp_dcs = (pmp_dcs < 0 ? 0 : pmp_dcs) + mw; pmp_seen[4] = 1; }
                else if (strncmp(channel, "ANE", 3) == 0) { pmp_ane = (pmp_ane < 0 ? 0 : pmp_ane) + mw; pmp_seen[2] = 1; }
            }
            continue;
        }
        if (strcmp(group, "CPU Stats") == 0 && strcmp(subgroup, "CPU Core Performance States") == 0) {
            int kind = -1; // 0 = ECPU lowest, 1 = MCPU middle/lower, 2 = PCPU highest
            if (strstr(channel, "ECPU") != NULL) kind = 0;
            else if (strstr(channel, "MCPU") != NULL) kind = 1;
            else if (strstr(channel, "PCPU") != NULL) kind = 2;
            if (kind < 0) continue;
            int tiers = g_pwr.cpu_tiers > 0 ? g_pwr.cpu_tiers : 2;
            int tier = 0;
            if (kind == 0) tier = 0;
            else if (kind == 2) tier = tiers - 1;
            else tier = (tiers >= 3) ? 1 : 0;
            if (tier < 0) tier = 0;
            if (tier >= 4) tier = 3;
            const float *freqs;
            int fn;
            if (tier == 0) { freqs = g_pwr.e_freqs; fn = g_pwr.e_freq_count; }
            else { freqs = g_pwr.p_freqs; fn = g_pwr.p_freq_count; }
            float avg_freq = 0.0f, active = 0.0f;
            if (fn > 0 && calc_freq_states(item, freqs, fn, &avg_freq, &active)) {
                tier_sum_freq[tier] += (double)(uint32_t)avg_freq;
                tier_freq_cores[tier] += 1;
                tier_active_sum[tier] += (double)active;
                tier_active_cores[tier] += 1;
                *out_have_cpu = 1;
            }
            continue;
        }
        if (strcmp(group, "GPU Stats") == 0 && strcmp(subgroup, "GPU Performance States") == 0) {
            if (strcmp(channel, "GPUPH") == 0 && g_pwr.gpu_state_freq_count > 1) {
                float avg_freq = 0.0f, active = 0.0f;
                if (calc_freq_states(item, g_pwr.gpu_freqs + 1, g_pwr.gpu_state_freq_count - 1, &avg_freq, &active)) {
                    gpu_freq = avg_freq;
                    gpu_active = active * 100.0f;
                    gpu_seen = 1;
                    *out_have_gpu = 1;
                }
            }
            continue;
        }
    }

    if (max_values > PRISM_POWER_CPU_MW) out[PRISM_POWER_CPU_MW] = clpc_seen[0] ? clpc_cpu : (em_seen[0] ? em_cpu : -1.0f);
    if (max_values > PRISM_POWER_GPU_MW) out[PRISM_POWER_GPU_MW] = clpc_seen[1] ? clpc_gpu : (em_seen[1] ? em_gpu : -1.0f);
    if (max_values > PRISM_POWER_ANE_MW) out[PRISM_POWER_ANE_MW] = clpc_seen[2] ? clpc_ane : (em_seen[2] ? em_ane : (pmp_seen[2] ? pmp_ane : -1.0f));
    if (max_values > PRISM_POWER_RAM_MW) out[PRISM_POWER_RAM_MW] = clpc_seen[3] ? clpc_ram : (em_seen[3] ? em_ram : (pmp_seen[3] ? pmp_ram : -1.0f));
    if (max_values > PRISM_POWER_DCS_MW) out[PRISM_POWER_DCS_MW] = clpc_seen[4] ? clpc_dcs : (em_seen[4] ? em_dcs : (pmp_seen[4] ? pmp_dcs : -1.0f));
    if (max_values > PRISM_POWER_PACKAGE_MW) out[PRISM_POWER_PACKAGE_MW] = clpc_seen[5] ? clpc_chip : (em_seen[5] ? em_chip : -1.0f);

    int tiers = g_pwr.cpu_tiers > 0 ? g_pwr.cpu_tiers : 2;
    double total_active_sum = 0.0;
    int total_expected = 0;
    for (int t = 0; t < tiers && t < 4; t++) {
        int expected = g_pwr.cpu_expected[t];
        int denom_freq = tier_freq_cores[t] > expected ? tier_freq_cores[t] : expected;
        int denom_act = tier_active_cores[t] > expected ? tier_active_cores[t] : expected;
        int fn = (t == 0) ? g_pwr.e_freq_count : g_pwr.p_freq_count;
        const float *freqs = (t == 0) ? g_pwr.e_freqs : g_pwr.p_freqs;
        float minf = fn > 0 ? freqs[0] : 0.0f;
        float tf = -1.0f;
        if (denom_freq > 0 && tier_freq_cores[t] > 0) {
            float avg = (float)(tier_sum_freq[t] / (double)denom_freq);
            if (avg < minf) avg = minf;
            tf = avg;
        }
        if (t == 0 && max_values > PRISM_POWER_E_FREQ_MHZ) out[PRISM_POWER_E_FREQ_MHZ] = tf;
        if (t == tiers - 1 && max_values > PRISM_POWER_P_FREQ_MHZ) out[PRISM_POWER_P_FREQ_MHZ] = tf;
        total_active_sum += tier_active_sum[t];
        total_expected += denom_act;
    }
    if (*out_have_cpu && total_expected > 0 && max_values > PRISM_POWER_CPU_ACTIVE) {
        out[PRISM_POWER_CPU_ACTIVE] = (float)(total_active_sum / (double)total_expected * 100.0);
    }
    if (max_values > PRISM_POWER_GPU_FREQ_MHZ) out[PRISM_POWER_GPU_FREQ_MHZ] = gpu_seen ? gpu_freq : -1.0f;
    if (max_values > PRISM_POWER_GPU_ACTIVE) out[PRISM_POWER_GPU_ACTIVE] = gpu_seen ? gpu_active : -1.0f;
}

int32_t prism_power_open(void) {
    if (g_pwr.initialized) return g_ior.available && g_pwr.subs != NULL;
    if (getenv("PRISM_NO_IOREPORT") != NULL) return 0;
    if (!load_ioreport()) return 0;

    int os_major = 0;
    char osver[64] = { 0 };
    if (sysctl_str("kern.osproductversion", osver, sizeof(osver)) == 0) {
        os_major = (int)strtol(osver, NULL, 10);
    }

    CFDictionaryRef all = g_ior.copy_all_channels(0, 0);
    if (all == NULL) return 0;
    CFTypeRef arr_ref = CFDictionaryGetValue(all, CFSTR("IOReportChannels"));
    CFMutableArrayRef selected = CFArrayCreateMutable(kCFAllocatorDefault, 0, &kCFTypeArrayCallBacks);
    if (selected == NULL) {
        CFRelease(all);
        return 0;
    }
    if (arr_ref != NULL && CFGetTypeID(arr_ref) == CFArrayGetTypeID()) {
        CFArrayRef arr = (CFArrayRef)arr_ref;
        CFIndex n = CFArrayGetCount(arr);
        for (CFIndex i = 0; i < n; i++) {
            CFDictionaryRef item = (CFDictionaryRef)CFArrayGetValueAtIndex(arr, i);
            if (item == NULL) continue;
            char group[96] = { 0 }, subgroup[96] = { 0 }, channel[128] = { 0 }, unit[32] = { 0 };
            cf_cstr(g_ior.channel_get_group(item), group, sizeof(group));
            cf_cstr(g_ior.channel_get_subgroup(item), subgroup, sizeof(subgroup));
            cf_cstr(g_ior.channel_get_channel_name(item), channel, sizeof(channel));
            cf_cstr(g_ior.channel_get_unit_label(item), unit, sizeof(unit));
            trim_right(unit);
            if (is_legacy_channel(group, subgroup, channel, unit)) CFArrayAppendValue(selected, item);
        }
    }
    add_clpc_channels(selected, os_major);
    if (CFArrayGetCount(selected) == 0) {
        CFRelease(selected);
        CFRelease(all);
        return 0;
    }

    CFMutableDictionaryRef request = CFDictionaryCreateMutableCopy(kCFAllocatorDefault, 0, all);
    if (request == NULL) {
        CFRelease(selected);
        CFRelease(all);
        return 0;
    }
    CFDictionarySetValue(request, CFSTR("IOReportChannels"), selected);
    CFMutableDictionaryRef subscribed = NULL;
    void *subs = g_ior.create_subscription(kCFAllocatorDefault, request, &subscribed, 0, NULL);
    CFRelease(request);
    CFRelease(selected);
    CFRelease(all);
    if (subs == NULL || subscribed == NULL) {
        if (subs != NULL) CFRelease(subs);
        if (subscribed != NULL) CFRelease(subscribed);
        return 0;
    }

    g_pwr.subs = subs;
    g_pwr.channels = subscribed;
    g_pwr.prev_sample = NULL;
    g_pwr.prev_ns = 0;
    load_freq_tables();

    CFDictionaryRef baseline = raw_sample();
    if (baseline == NULL) {
        CFRelease(subs);
        CFRelease(subscribed);
        g_pwr.subs = NULL;
        g_pwr.channels = NULL;
        return 0;
    }
    g_pwr.prev_sample = baseline;
    g_pwr.prev_ns = now_ns();
    g_pwr.initialized = 1;
    return 1;
}

int32_t prism_power_sample(float *out, int32_t max_values) {
    if (out == NULL || max_values <= 0) return -1;
    for (int i = 0; i < max_values; i++) out[i] = -1.0f;
    if (g_pwr.subs == NULL || g_pwr.channels == NULL) return -1;
    CFDictionaryRef cur = raw_sample();
    if (cur == NULL) return -1;
    uint64_t now = now_ns();
    if (g_pwr.prev_sample == NULL) {
        g_pwr.prev_sample = cur;
        g_pwr.prev_ns = now;
        return 0;
    }
    uint64_t dt_ns = now > g_pwr.prev_ns ? now - g_pwr.prev_ns : 1;
    if (dt_ns < 250000000ull) {
        CFRelease(cur);
        return 0;
    }
    CFDictionaryRef delta = g_ior.create_samples_delta(g_pwr.prev_sample, cur, NULL);
    CFRelease(g_pwr.prev_sample);
    g_pwr.prev_sample = cur;
    g_pwr.prev_ns = now;
    if (delta == NULL) return -1;
    int have_cpu = 0, have_gpu = 0;
    parse_sample(delta, (double)dt_ns / 1e9, out, max_values, &have_cpu, &have_gpu);
    CFRelease(delta);
    return 1;
}

void prism_power_close(void) {
    if (g_pwr.prev_sample != NULL) { CFRelease(g_pwr.prev_sample); g_pwr.prev_sample = NULL; }
    if (g_pwr.channels != NULL) { CFRelease(g_pwr.channels); g_pwr.channels = NULL; }
    if (g_pwr.subs != NULL) { CFRelease(g_pwr.subs); g_pwr.subs = NULL; }
    g_pwr.initialized = 0;
    // g_ior/dlopen handle is intentionally kept for process lifetime.
}
