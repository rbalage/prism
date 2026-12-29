// macscope: the small C shim over the Mach and sysctl calls Blood cannot name
// directly (mach_task_self_ is a global, host_processor_info hands back a
// vm_allocate'd array). Everything else is plain Blood FFI.
#include <mach/mach.h>
#include <mach/mach_host.h>
#include <mach/processor_info.h>
#include <mach/vm_statistics.h>
#include <sys/sysctl.h>
#include <sys/time.h>
#include <unistd.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

// Per-logical-CPU tick counters: out[4*i+0]=user, +1=system, +2=idle, +3=nice.
// Returns the number of CPUs written, or -1 when the kernel call fails.
int istat_cpu_ticks(uint64_t *out, int max_cores) {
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
int istat_vm_stats(uint64_t *out) {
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
int istat_loadavg(double *out) {
    return getloadavg(out, 3);
}

// Seconds since boot, or 0 when kern.boottime is unreadable.
uint64_t istat_uptime(void) {
    struct timeval boot;
    size_t len = sizeof(boot);
    int mib[2] = {CTL_KERN, KERN_BOOTTIME};
    if (sysctl(mib, 2, &boot, &len, NULL, 0) != 0) return 0;
    time_t now = time(NULL);
    if (now < boot.tv_sec) return 0;
    return (uint64_t)(now - boot.tv_sec);
}

// sysctlbyname into a text buffer; returns the byte count or -1.
int istat_sysctl_str(const char *name, size_t name_len, char *out, size_t max) {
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
uint64_t istat_sysctl_u64(const char *name, size_t name_len) {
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
int istat_swap_usage(uint64_t *out) {
    struct xsw_usage xsu;
    size_t len = sizeof(xsu);
    if (sysctlbyname("vm.swapusage", &xsu, &len, NULL, 0) != 0) return -1;
    out[0] = (uint64_t)xsu.xsu_total;
    out[1] = (uint64_t)xsu.xsu_used;
    return 0;
}
