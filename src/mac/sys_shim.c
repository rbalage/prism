// Prism: the small C shim over the Mach and sysctl calls Blood cannot name
// directly (mach_task_self_ is a global, host_processor_info hands back a
// vm_allocate'd array). Everything else is plain Blood FFI.
#include <mach/mach.h>
#include <mach/mach_host.h>
#include <mach/mach_time.h>
#include <mach/processor_info.h>
#include <mach/vm_statistics.h>
#include <sys/sysctl.h>
#include <sys/time.h>
#include <libproc.h>
#include <sys/proc_info.h>
#include <unistd.h>
#include <errno.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <stddef.h>

// Per-logical-CPU tick counters: out[4*i+0]=user, +1=system, +2=idle, +3=nice.
// Returns the number of CPUs written, or -1 when the kernel call fails.
int prism_cpu_ticks(uint64_t *out, int max_cores) {
    natural_t count = 0;
    processor_info_array_t info = NULL;
    mach_msg_type_number_t info_count = 0;
    kern_return_t kr = host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &count, &info, &info_count);
    if (kr != KERN_SUCCESS || info == NULL) return -1;
    int n = (int)count;
    if (n > max_cores) n = max_cores;
    processor_cpu_load_info_t cpus = (processor_cpu_load_info_t)info;
    for (int i = 0; i < n; i++) {
        out[4 * i + 0] = (uint64_t)cpus[i].cpu_ticks[CPU_STATE_USER];
        out[4 * i + 1] = (uint64_t)cpus[i].cpu_ticks[CPU_STATE_SYSTEM];
        out[4 * i + 2] = (uint64_t)cpus[i].cpu_ticks[CPU_STATE_IDLE];
        out[4 * i + 3] = (uint64_t)cpus[i].cpu_ticks[CPU_STATE_NICE];
    }
    vm_deallocate(mach_task_self(), (vm_address_t)info, info_count * sizeof(integer_t));
    return n;
}

// VM page counts in bytes: 0 free, 1 active, 2 inactive, 3 wired, 4 compressor,
// 5 internal (anonymous), 6 external (file-backed), 7 purgeable, 8 speculative.
int prism_vm_stats(uint64_t *out) {
    vm_statistics64_data_t vm;
    mach_msg_type_number_t count = HOST_VM_INFO64_COUNT;
    kern_return_t kr = host_statistics64(mach_host_self(), HOST_VM_INFO64, (host_info64_t)&vm, &count);
    if (kr != KERN_SUCCESS) return -1;
    vm_size_t page = 0;
    if (host_page_size(mach_host_self(), &page) != KERN_SUCCESS) page = 16384;
    out[0] = (uint64_t)vm.free_count * page;
    out[1] = (uint64_t)vm.active_count * page;
    out[2] = (uint64_t)vm.inactive_count * page;
    out[3] = (uint64_t)vm.wire_count * page;
    out[4] = (uint64_t)vm.compressor_page_count * page;
    out[5] = (uint64_t)vm.internal_page_count * page;
    out[6] = (uint64_t)vm.external_page_count * page;
    out[7] = (uint64_t)vm.purgeable_count * page;
    out[8] = (uint64_t)vm.speculative_count * page;
    return 0;
}

// 1/5/15 minute load averages; returns the count filled (3) or -1.
int prism_loadavg(double *out) {
    return getloadavg(out, 3);
}

// Seconds spent asleep since boot. mach_absolute_time() stops while the
// system sleeps; mach_continuous_time() keeps counting, so their scaled
// difference is the accumulated sleep time.
uint64_t prism_sleep_seconds(void) {
    uint64_t continuous = mach_continuous_time();
    uint64_t absolute = mach_absolute_time();
    if (continuous <= absolute) return 0;
    mach_timebase_info_data_t tb;
    if (mach_timebase_info(&tb) != KERN_SUCCESS || tb.denom == 0) return 0;
    __uint128_t ns = ((__uint128_t)(continuous - absolute) * (__uint128_t)tb.numer) / (__uint128_t)tb.denom;
    return (uint64_t)(ns / 1000000000ULL);
}

// Seconds since boot, or 0 when kern.boottime is unreadable.
uint64_t prism_uptime(void) {
    struct timeval boot;
    size_t len = sizeof(boot);
    int mib[2] = {CTL_KERN, KERN_BOOTTIME};
    if (sysctl(mib, 2, &boot, &len, NULL, 0) != 0) return 0;
    time_t now = time(NULL);
    if (now < boot.tv_sec) return 0;
    return (uint64_t)(now - boot.tv_sec);
}

// Compact process table for the Blood collector: one KERN_PROC_ALL sysctl plus
// one proc_pidinfo(PROC_PIDTASKINFO) per process (instead of a sysctl per PID)
// is ~10x faster than per-process KERN_PROC_PID lookups. Records are 96 bytes,
// little-endian:
//   0 pid u32 | 4 ppid u32 | 8 euid u32 | 12 ruid u32 | 16 state u32 |
//   20 threads u32 | 24 vsz u64 | 32 rss u64 | 40 cpu ticks u64 |
//   48 start_sec i64 | 56 start_usec u32 | 64 name[32]
_Static_assert(sizeof(struct kinfo_proc) == 648, "Unexpected Darwin kinfo_proc size");
// Keep the C struct layout and the Blood-side kinfo_proc offsets in sync.
_Static_assert(offsetof(struct kinfo_proc, kp_proc.p_un.__p_starttime.tv_sec) == 0, "kinfo start_sec offset");
_Static_assert(offsetof(struct kinfo_proc, kp_proc.p_un.__p_starttime.tv_usec) == 8, "kinfo start_usec offset");
_Static_assert(offsetof(struct kinfo_proc, kp_proc.p_stat) == 36, "kinfo p_stat offset");
_Static_assert(offsetof(struct kinfo_proc, kp_proc.p_pid) == 40, "kinfo p_pid offset");
_Static_assert(offsetof(struct kinfo_proc, kp_proc.p_comm) == 243, "kinfo p_comm offset");
_Static_assert(offsetof(struct kinfo_proc, kp_eproc.e_pcred.p_ruid) == 392, "kinfo ruid offset");
_Static_assert(offsetof(struct kinfo_proc, kp_eproc.e_ucred.cr_uid) == 420, "kinfo euid offset");
_Static_assert(offsetof(struct kinfo_proc, kp_eproc.e_ppid) == 560, "kinfo ppid offset");
#define PRISM_PROC_RECORD_SIZE 96
static void prism_put_u32(char *p, uint32_t v) {
    p[0] = (char)(v & 0xFFu); p[1] = (char)((v >> 8) & 0xFFu);
    p[2] = (char)((v >> 16) & 0xFFu); p[3] = (char)((v >> 24) & 0xFFu);
}
static void prism_put_u64(char *p, uint64_t v) {
    prism_put_u32(p, (uint32_t)(v & 0xFFFFFFFFu));
    prism_put_u32(p + 4, (uint32_t)(v >> 32));
}
int32_t prism_proc_table(char *out, int32_t max_records) {
    if (out == NULL || max_records <= 0) return -1;
    int mib[4] = { CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0 };
    size_t need = 0;
    if (sysctl(mib, 4, NULL, &need, NULL, 0) != 0 || need < sizeof(struct kinfo_proc)) return -1;
    size_t alloc = need + need / 4u + 4096u;
    static char *buf = NULL;
    static size_t cap = 0;
    if (alloc > cap) {
        char *grown = (char *)realloc(buf, alloc);
        if (grown == NULL) return -1;
        buf = grown; cap = alloc;
    }
    if (buf == NULL || cap < sizeof(struct kinfo_proc)) return -1;
    size_t len = cap;
    for (int attempt = 0; attempt < 4; attempt++) {
        if (sysctl(mib, 4, buf, &len, NULL, 0) == 0) break;
        if (errno != ENOMEM) return -1;
        size_t grow = cap + cap / 2u + 4096u;
        if (grow <= cap || grow > (size_t)64u * 1024u * 1024u) return -1;
        char *grown = (char *)realloc(buf, grow);
        if (grown == NULL) return -1;
        buf = grown; cap = grow; len = cap;
    }
    if (len < sizeof(struct kinfo_proc)) return -1;
    const size_t rec = sizeof(struct kinfo_proc);
    int32_t count = 0;
    for (size_t off = 0; off + rec <= len && count < max_records; off += rec) {
        const struct kinfo_proc *kp = (const struct kinfo_proc *)(buf + off);
        uint32_t pid = (uint32_t)kp->kp_proc.p_pid;
        uint32_t ppid = (uint32_t)kp->kp_eproc.e_ppid;
        uint32_t ruid = (uint32_t)kp->kp_eproc.e_pcred.p_ruid;
        uint32_t euid = (uint32_t)kp->kp_eproc.e_ucred.cr_uid;
        uint32_t usec = (uint32_t)kp->kp_proc.p_un.__p_starttime.tv_usec;
        int64_t start_sec = (int64_t)kp->kp_proc.p_un.__p_starttime.tv_sec;
        uint8_t stat = (uint8_t)kp->kp_proc.p_stat;
        struct proc_taskinfo ti;
        int got = proc_pidinfo((int)pid, PROC_PIDTASKINFO, 0, &ti, sizeof(ti)) == (int)sizeof(ti);
        uint32_t state = (uint32_t)stat;
        uint32_t threads = 0;
        uint64_t vsz = 0, rss = 0, ticks = 0;
        if (got) {
            vsz = (uint64_t)ti.pti_virtual_size;
            rss = (uint64_t)ti.pti_resident_size;
            threads = (uint32_t)ti.pti_threadnum;
            ticks = (uint64_t)ti.pti_total_user + (uint64_t)ti.pti_total_system;
            if (state == 2u && ti.pti_numrunning == 0) state = 3u;
        } else if (state == 2u) {
            state = 0u;
        }
        char *r = out + (size_t)count * PRISM_PROC_RECORD_SIZE;
        memset(r, 0, PRISM_PROC_RECORD_SIZE);
        prism_put_u32(r + 0, pid);
        prism_put_u32(r + 4, ppid);
        prism_put_u32(r + 8, euid);
        prism_put_u32(r + 12, ruid);
        prism_put_u32(r + 16, state);
        prism_put_u32(r + 20, threads);
        prism_put_u64(r + 24, vsz);
        prism_put_u64(r + 32, rss);
        prism_put_u64(r + 40, ticks);
        prism_put_u64(r + 48, (uint64_t)start_sec);
        prism_put_u32(r + 56, usec);
        memcpy(r + 64, kp->kp_proc.p_comm, 17);
        ++count;
    }
    return count;
}

// sysctlbyname into a text buffer; returns the byte count or -1.
int prism_sysctl_str(const char *name, size_t name_len, char *out, size_t max) {
    char key[128];
    if (name_len == 0 || name_len >= sizeof(key)) return -1;
    memcpy(key, name, name_len);
    key[name_len] = 0;
    size_t len = max;
    if (sysctlbyname(key, out, &len, NULL, 0) != 0) return -1;
    if (len > 0 && len < max) out[len] = 0;
    else if (max > 0) out[max - 1] = 0;
    return (int)len;
}

// sysctlbyname as an unsigned 64-bit integer (0 when missing or not numeric).
uint64_t prism_sysctl_u64(const char *name, size_t name_len) {
    char key[128];
    if (name_len == 0 || name_len >= sizeof(key)) return 0;
    memcpy(key, name, name_len);
    key[name_len] = 0;
    uint64_t v = 0;
    size_t len = sizeof(v);
    if (sysctlbyname(key, &v, &len, NULL, 0) != 0) return 0;
    if (len == 4) {
        uint32_t v32 = 0;
        memcpy(&v32, &v, 4);
        return (uint64_t)v32;
    }
    return v;
}

// vm.swapusage as (total, used) bytes; returns 0 on success, -1 on failure.
int prism_swap_usage(uint64_t *out) {
    struct xsw_usage xsu;
    size_t len = sizeof(xsu);
    if (sysctlbyname("vm.swapusage", &xsu, &len, NULL, 0) != 0) return -1;
    out[0] = (uint64_t)xsu.xsu_total;
    out[1] = (uint64_t)xsu.xsu_used;
    return 0;
}
