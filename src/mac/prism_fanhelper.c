// Small privileged helper for Apple Silicon SMC fan writes. It is installed
// once as a root-owned setuid binary after the user authorizes it, and only
// accepts validated fan index / RPM arguments (no arbitrary SMC keys).
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "smc_shim.c"

int main(int argc, char **argv) {
    if (argc < 2) return 2;
    if (strcmp(argv[1], "restore") == 0) {
        uint32_t handle = prism_smc_open();
        if (handle == 0) return 3;
        int rc = prism_smc_restore_all_auto(handle);
        prism_smc_close(handle);
        return rc == 0 ? 0 : 4;
    }
    if (strcmp(argv[1], "write") == 0 && argc == 4) {
        char *end = NULL;
        long index = strtol(argv[2], &end, 10);
        if (end == NULL || *end != '\0' || index < 0 || index >= PRISM_SMC_MAX_FANS) return 2;
        end = NULL;
        float rpm = strtof(argv[3], &end);
        if (end == NULL || *end != '\0' || !isfinite(rpm)) return 2;
        if (rpm > 10000.0f) rpm = 10000.0f;
        uint32_t handle = prism_smc_open();
        if (handle == 0) return 3;
        int rc = prism_smc_set_target(handle, (int32_t)index, rpm);
        prism_smc_close(handle);
        return rc == 0 ? 0 : 4;
    }
    return 2;
}
