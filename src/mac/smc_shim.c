// Direct AppleSMCKeysEndpoint bridge for fan RPM readings and target writes.
// The Blood declarations live in smc.blood; this file deliberately has no
// Blood dependencies so it can also be used by a small native test harness.
#include <IOKit/IOKitLib.h>
#include <mach/mach.h>
#include <math.h>
#include <pthread.h>
#include <time.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>
#include <unistd.h>
#include <sys/sysctl.h>
#include "smc_temps_data.h"

#define PRISM_SMC_MAX_FANS 8
#define PRISM_SMC_CMD_READ_VALUE 5
#define PRISM_SMC_CMD_WRITE_VALUE 6
#define PRISM_SMC_CMD_KEY_BY_INDEX 8
#define PRISM_SMC_CMD_KEY_INFO 9
#define PRISM_SMC_RESULT_NOT_FOUND 132
#define PRISM_SMC_RESULT_KEY_SIZE_MISMATCH 135
#define PRISM_SMC_FLOAT_TYPE 1718383648u // FourCC "flt ".

// Negative results are errors; zero is a valid empty fan list or successful write.
#define PRISM_SMC_ERR_INVALID -1
#define PRISM_SMC_ERR_UNAVAILABLE -2
#define PRISM_SMC_ERR_IOKIT -3
#define PRISM_SMC_ERR_KEY -4
#define PRISM_SMC_ERR_TYPE -5

// The app samples fans every few seconds. Cache the actual-key list per
// connection instead of walking every SMC key on each sample.
#define PRISM_SMC_MAX_TEMP_KEYS 512
#define PRISM_SMC_MAX_TEMP_SENSORS 16

static uint32_t prism_smc_cache_handle = 0;
static int prism_smc_cache_count = -1;
static char prism_smc_cache_keys[PRISM_SMC_MAX_FANS][5];

static uint32_t prism_smc_temp_handle = 0;
static int prism_smc_temp_count = -1;
static char prism_smc_temp_keys[PRISM_SMC_MAX_TEMP_KEYS][5];
static uint32_t prism_smc_temp_infos[PRISM_SMC_MAX_TEMP_KEYS][3];

// These layouts mirror the repr(C) SMC key structs. In particular,
// do not pack KeyData: its natural alignment produces the 80-byte SMC payload.
typedef struct {
    uint8_t major, minor, build, reserved;
    uint16_t release;
} PrismSmcVersion;

typedef struct {
    uint16_t version, length;
    uint32_t cpu_p_limit, gpu_p_limit, mem_p_limit;
} PrismSmcPLimitData;

typedef struct {
    uint32_t data_size, data_type;
    uint8_t data_attributes;
} PrismSmcKeyInfo;

typedef struct {
    uint32_t key;
    PrismSmcVersion vers;
    PrismSmcPLimitData p_limit_data;
    PrismSmcKeyInfo key_info;
    uint8_t result, status, data8;
    uint32_t data32;
    uint8_t bytes[32];
} PrismSmcKeyData;

_Static_assert(sizeof(PrismSmcKeyData) == 80, "Unexpected SMC KeyData layout");
_Static_assert(offsetof(PrismSmcKeyData, data32) == 44, "Unexpected SMC data32 offset");
_Static_assert(offsetof(PrismSmcKeyData, bytes) == 48, "Unexpected SMC bytes offset");

// Key-info cache for curated temperature/airflow/memory keys. The open-panel
// 1 Hz temperature refresh reads the same ~80 keys every second; caching the
// immutable key metadata halves the SMC round-trips without stale values.
#define PRISM_SMC_INFO_CACHE_SIZE 128
static struct {
    uint32_t handle;
    uint32_t key_id;
    PrismSmcKeyInfo info;
    int valid;
} prism_smc_info_cache[PRISM_SMC_INFO_CACHE_SIZE];
static int prism_smc_info_cache_next = 0;

static void prism_smc_info_cache_reset(void) {
    memset(prism_smc_info_cache, 0, sizeof(prism_smc_info_cache));
    prism_smc_info_cache_next = 0;
}

static uint32_t prism_smc_key_id(const char key[5]) {
    return ((uint32_t)(uint8_t)key[0] << 24) |
           ((uint32_t)(uint8_t)key[1] << 16) |
           ((uint32_t)(uint8_t)key[2] << 8) |
           (uint32_t)(uint8_t)key[3];
}

static void prism_smc_key_name(uint32_t id, char key[5]) {
    key[0] = (char)((id >> 24) & 0xff);
    key[1] = (char)((id >> 16) & 0xff);
    key[2] = (char)((id >> 8) & 0xff);
    key[3] = (char)(id & 0xff);
    key[4] = '\0';
}

// Selector 2 is the AppleSMCKeysEndpoint struct-method channel. A fresh output
// buffer and an explicit size check prevent short responses being read as data.
static int prism_smc_call_raw(io_connect_t connection, PrismSmcKeyData *input,
                              PrismSmcKeyData *output, uint8_t *smc_result) {
    if (connection == 0) return PRISM_SMC_ERR_UNAVAILABLE;
    memset(output, 0, sizeof(*output));
    size_t output_size = sizeof(*output);
    kern_return_t kr = IOConnectCallStructMethod(connection, 2, input, sizeof(*input),
                                                 output, &output_size);
    if (kr != KERN_SUCCESS || output_size != sizeof(*output)) return PRISM_SMC_ERR_IOKIT;
    if (smc_result != NULL) *smc_result = output->result;
    return 0;
}

static int prism_smc_call(io_connect_t connection, PrismSmcKeyData *input,
                          PrismSmcKeyData *output) {
    uint8_t result = 0;
    int rc = prism_smc_call_raw(connection, input, output, &result);
    if (rc != 0) return rc;
    if (result != 0) return PRISM_SMC_ERR_KEY;
    return 0;
}

static int prism_smc_read_key_info(io_connect_t connection, uint32_t key_id,
                                   PrismSmcKeyInfo *info) {
    PrismSmcKeyData input;
    memset(&input, 0, sizeof(input));
    input.data8 = PRISM_SMC_CMD_KEY_INFO;
    input.key = key_id;
    PrismSmcKeyData output;
    int rc = prism_smc_call(connection, &input, &output);
    if (rc != 0) return rc;
    *info = output.key_info;
    return 0;
}

static int prism_smc_read_value(io_connect_t connection, uint32_t key_id,
                                PrismSmcKeyInfo info, PrismSmcKeyData *output) {
    PrismSmcKeyData input;
    memset(&input, 0, sizeof(input));
    input.data8 = PRISM_SMC_CMD_READ_VALUE;
    input.key = key_id;
    input.key_info = info;
    return prism_smc_call(connection, &input, output);
}

// Read a four-byte little-endian SMC float. Missing keys and wrong types are
// reported separately so callers can skip a fan without losing the whole sample.
static int prism_smc_read_float(io_connect_t connection, const char key[5], float *value) {
    if (value == NULL) return PRISM_SMC_ERR_INVALID;
    *value = 0.0f;
    PrismSmcKeyInfo info;
    int rc = prism_smc_read_key_info(connection, prism_smc_key_id(key), &info);
    if (rc != 0) return rc;
    if (info.data_size != 4 || info.data_type != PRISM_SMC_FLOAT_TYPE)
        return PRISM_SMC_ERR_TYPE;
    PrismSmcKeyData output;
    rc = prism_smc_read_value(connection, prism_smc_key_id(key), info, &output);
    if (rc != 0) return rc;
    uint32_t bits = (uint32_t)output.bytes[0] |
                    ((uint32_t)output.bytes[1] << 8) |
                    ((uint32_t)output.bytes[2] << 16) |
                    ((uint32_t)output.bytes[3] << 24);
    memcpy(value, &bits, sizeof(bits));
    if (!isfinite(*value) || *value < 0.0f) return PRISM_SMC_ERR_TYPE;
    return 0;
}

static int prism_smc_read_float_cached(io_connect_t connection, const char key[5], float *value) {
    if (value == NULL) return PRISM_SMC_ERR_INVALID;
    *value = 0.0f;
    uint32_t key_id = prism_smc_key_id(key);
    PrismSmcKeyInfo info;
    int found = 0;
    for (int i = 0; i < PRISM_SMC_INFO_CACHE_SIZE; ++i) {
        if (prism_smc_info_cache[i].valid && prism_smc_info_cache[i].handle == (uint32_t)connection &&
            prism_smc_info_cache[i].key_id == key_id) {
            info = prism_smc_info_cache[i].info;
            found = 1;
            break;
        }
    }
    if (!found) {
        if (prism_smc_read_key_info(connection, key_id, &info) != 0) return PRISM_SMC_ERR_KEY;
        int slot = prism_smc_info_cache_next;
        prism_smc_info_cache_next = (prism_smc_info_cache_next + 1) % PRISM_SMC_INFO_CACHE_SIZE;
        prism_smc_info_cache[slot].handle = (uint32_t)connection;
        prism_smc_info_cache[slot].key_id = key_id;
        prism_smc_info_cache[slot].info = info;
        prism_smc_info_cache[slot].valid = 1;
    }
    if (info.data_size != 4 || info.data_type != PRISM_SMC_FLOAT_TYPE) return PRISM_SMC_ERR_TYPE;
    PrismSmcKeyData output;
    if (prism_smc_read_value(connection, key_id, info, &output) != 0) return PRISM_SMC_ERR_KEY;
    uint32_t bits = (uint32_t)output.bytes[0] |
                    ((uint32_t)output.bytes[1] << 8) |
                    ((uint32_t)output.bytes[2] << 16) |
                    ((uint32_t)output.bytes[3] << 24);
    memcpy(value, &bits, sizeof(bits));
    if (!isfinite(*value) || *value < 0.0f) return PRISM_SMC_ERR_TYPE;
    return 0;
}

static int prism_smc_write_raw(io_connect_t connection, uint32_t key_id,
                               uint32_t data_size, const uint8_t *bytes,
                               size_t byte_count, uint8_t *smc_result) {
    if (bytes == NULL || byte_count > 32) return PRISM_SMC_ERR_INVALID;
    PrismSmcKeyData input;
    memset(&input, 0, sizeof(input));
    input.data8 = PRISM_SMC_CMD_WRITE_VALUE;
    input.key = key_id;
    // The SMC write channel expects only dataSize in keyInfo. Passing the
    // complete read metadata makes AppleSMCClient reject the write with
    // kIOReturnUnsupported on Apple Silicon.
    input.key_info.data_size = data_size;
    memcpy(input.bytes, bytes, byte_count);
    PrismSmcKeyData output;
    return prism_smc_call_raw(connection, &input, &output, smc_result);
}

static int prism_smc_write_float(io_connect_t connection, const char key[5], float value) {
    PrismSmcKeyInfo info;
    int rc = prism_smc_read_key_info(connection, prism_smc_key_id(key), &info);
    if (rc != 0) return rc;
    if (info.data_size != 4 || info.data_type != PRISM_SMC_FLOAT_TYPE)
        return PRISM_SMC_ERR_TYPE;
    uint32_t bits;
    memcpy(&bits, &value, sizeof(bits));
    uint8_t bytes[4] = {
        (uint8_t)(bits & 0xff), (uint8_t)((bits >> 8) & 0xff),
        (uint8_t)((bits >> 16) & 0xff), (uint8_t)((bits >> 24) & 0xff),
    };
    uint8_t result = 0;
    rc = prism_smc_write_raw(connection, prism_smc_key_id(key), info.data_size,
                             bytes, sizeof(bytes), &result);
    if (rc != 0) return rc;
    // Some firmware answers F<n>Tg writes with kSMCKeySizeMismatch (0x87)
    // even though the target value is applied. Treat that as success.
    if (result == 0 || result == PRISM_SMC_RESULT_KEY_SIZE_MISMATCH) return 0;
    return PRISM_SMC_ERR_KEY;
}

static int prism_smc_write_byte(io_connect_t connection, const char key[5], uint8_t value) {
    PrismSmcKeyInfo info;
    int rc = prism_smc_read_key_info(connection, prism_smc_key_id(key), &info);
    if (rc != 0) return rc;
    if (info.data_size != 1) return PRISM_SMC_ERR_TYPE;
    uint8_t result = 0;
    rc = prism_smc_write_raw(connection, prism_smc_key_id(key), info.data_size,
                             &value, 1, &result);
    if (rc != 0) return rc;
    return result == 0 ? 0 : PRISM_SMC_ERR_KEY;
}

static int prism_smc_read_byte_value(io_connect_t connection, const char key[5],
                                     PrismSmcKeyInfo info, uint8_t *value) {
    if (value == NULL) return PRISM_SMC_ERR_INVALID;
    PrismSmcKeyData output;
    int rc = prism_smc_read_value(connection, prism_smc_key_id(key), info, &output);
    if (rc != 0) return rc;
    *value = output.bytes[0];
    return 0;
}

static int prism_smc_key_count(io_connect_t connection, uint32_t *count) {
    const char key[5] = { '#', 'K', 'E', 'Y', '\0' };
    PrismSmcKeyInfo info;
    int rc = prism_smc_read_key_info(connection, prism_smc_key_id(key), &info);
    if (rc != 0) return rc;
    if (info.data_size < 4 || info.data_size > 32) return PRISM_SMC_ERR_TYPE;
    PrismSmcKeyData output;
    rc = prism_smc_read_value(connection, prism_smc_key_id(key), info, &output);
    if (rc != 0) return rc;
    // #KEY is a big-endian u32, unlike the little-endian float payloads.
    *count = ((uint32_t)output.bytes[0] << 24) |
             ((uint32_t)output.bytes[1] << 16) |
             ((uint32_t)output.bytes[2] << 8) |
             (uint32_t)output.bytes[3];
    return 0;
}

static int prism_smc_key_by_index(io_connect_t connection, uint32_t index, char key[5]) {
    PrismSmcKeyData input;
    memset(&input, 0, sizeof(input));
    input.data8 = PRISM_SMC_CMD_KEY_BY_INDEX;
    input.data32 = index;
    PrismSmcKeyData output;
    int rc = prism_smc_call(connection, &input, &output);
    if (rc != 0) return rc;
    prism_smc_key_name(output.key, key);
    return 0;
}

static int prism_smc_is_actual_key(const char key[5]) {
    // F0Ac, F1Ac, ...; the first two bytes identify the fan and suffix the value.
    return key[0] == 'F' && key[1] >= '0' && key[1] <= '9' &&
           key[2] == 'A' && key[3] == 'c' && key[4] == '\0';
}

// Keep the lexicographically first eight actual keys, even if the SMC enumerates
// them out of order. This also removes duplicates before fan indices are exposed.
static void prism_smc_insert_key(char keys[PRISM_SMC_MAX_FANS][5], int *count,
                                 const char key[5]) {
    int at = 0;
    while (at < *count && strcmp(keys[at], key) < 0) ++at;
    if (at < *count && strcmp(keys[at], key) == 0) return;
    if (*count == PRISM_SMC_MAX_FANS && at == PRISM_SMC_MAX_FANS) return;
    int last = (*count < PRISM_SMC_MAX_FANS) ? *count : PRISM_SMC_MAX_FANS - 1;
    for (int j = last; j > at; --j) memcpy(keys[j], keys[j - 1], 5);
    memcpy(keys[at], key, 5);
    if (*count < PRISM_SMC_MAX_FANS) ++*count;
}

static int prism_smc_collect_keys(io_connect_t connection,
                                  char keys[PRISM_SMC_MAX_FANS][5], int *count) {
    if (connection == (io_connect_t)prism_smc_cache_handle && prism_smc_cache_count >= 0) {
        memcpy(keys, prism_smc_cache_keys, sizeof(prism_smc_cache_keys));
        *count = prism_smc_cache_count;
        return 0;
    }
    uint32_t total = 0;
    int rc = prism_smc_key_count(connection, &total);
    if (rc != 0) return rc;
    *count = 0;
    for (uint32_t i = 0; i < total; ++i) {
        char key[5];
        if (prism_smc_key_by_index(connection, i, key) != 0) continue;
        if (prism_smc_is_actual_key(key)) prism_smc_insert_key(keys, count, key);
    }
    // Fallback for machines where key enumeration misses the fan keys: probe
    // F0Ac..F7Ac directly so the fan list never empties when the SMC is readable.
    for (int fan = 0; fan < PRISM_SMC_MAX_FANS; ++fan) {
        char candidate[5] = { 'F', (char)('0' + fan), 'A', 'c', '\0' };
        float probe_value = 0.0f;
        if (prism_smc_read_float(connection, candidate, &probe_value) == 0) {
            prism_smc_insert_key(keys, count, candidate);
        }
    }
    prism_smc_cache_handle = (uint32_t)connection;
    prism_smc_cache_count = *count;
    memcpy(prism_smc_cache_keys, keys, sizeof(prism_smc_cache_keys));
    return 0;
}

// Collect all float temperature keys beginning with Tp/Tg/Te. The list is
// cached per connection because the SMC exposes ~150 thermal keys and the
// key-info lookup is the expensive part.
static int prism_smc_collect_temp_keys(io_connect_t connection) {
    if (connection == (io_connect_t)prism_smc_temp_handle && prism_smc_temp_count >= 0) return 0;
    uint32_t total = 0;
    int rc = prism_smc_key_count(connection, &total);
    if (rc != 0) return rc;
    prism_smc_temp_count = 0;
    for (uint32_t i = 0; i < total && prism_smc_temp_count < PRISM_SMC_MAX_TEMP_KEYS; ++i) {
        char key[5];
        if (prism_smc_key_by_index(connection, i, key) != 0) continue;
        if (!(key[0] == 'T' && (key[1] == 'p' || key[1] == 'g' || key[1] == 'e'))) continue;
        PrismSmcKeyInfo info;
        memset(&info, 0, sizeof(info));
        if (prism_smc_read_key_info(connection, prism_smc_key_id(key), &info) != 0) continue;
        if (info.data_size != 4 || info.data_type != PRISM_SMC_FLOAT_TYPE) continue;
        int at = prism_smc_temp_count++;
        memcpy(prism_smc_temp_keys[at], key, 5);
        prism_smc_temp_infos[at][0] = info.data_size;
        prism_smc_temp_infos[at][1] = info.data_type;
        prism_smc_temp_infos[at][2] = info.data_attributes;
    }
    prism_smc_temp_handle = (uint32_t)connection;
    return 0;
}

// Reads SMC temperatures directly (no external tool): fills summary[0]=CPU
// average (Tp/Te), summary[1]=GPU average (Tg), summary[2]=hottest reading and
// returns up to max_sensors individual hottest sensors (values + 8-byte names).
static int prism_smc_live_idx[PRISM_SMC_MAX_TEMP_KEYS];
static int prism_smc_live_n = 0;
static int prism_smc_hot_idx[PRISM_SMC_MAX_TEMP_SENSORS];
static int prism_smc_hot_n = 0;
static uint32_t prism_smc_live_handle = 0;

static int prism_smc_temp_read_one(io_connect_t connection, int index, float *out) {
    PrismSmcKeyInfo info;
    info.data_size = prism_smc_temp_infos[index][0];
    info.data_type = prism_smc_temp_infos[index][1];
    info.data_attributes = (uint8_t)prism_smc_temp_infos[index][2];
    PrismSmcKeyData output;
    if (prism_smc_read_value(connection, prism_smc_key_id(prism_smc_temp_keys[index]), info, &output) != 0) return 0;
    float v = 0.0f;
    memcpy(&v, output.bytes, 4);
    if (!isfinite(v) || v < 10.0f || v > 125.0f) return 0;
    *out = v;
    return 1;
}

// Reads SMC temperatures directly: fills summary[0]=CPU average (Tp/Te),
// summary[1]=GPU average (Tg), summary[2]=hottest reading and returns up to
// max_sensors individual hottest sensors (values + 8-byte names). The first
// call scans every Tp/Te/Tg key to discover the live sensor set; later calls
// read a representative subset (all E-core keys + evenly spaced P/GPU keys +
// the previous hottest sensors), which cuts a 10 s thermal refresh from ~34 ms
// to ~10 ms without visibly changing the averages.
static int32_t prism_smc_read_thermal_sync(uint32_t handle, float *summary, float *values,
                               char *names, int32_t max_sensors) {
    if (summary == NULL || values == NULL || names == NULL || max_sensors <= 0 || max_sensors > PRISM_SMC_MAX_TEMP_SENSORS)
        return PRISM_SMC_ERR_INVALID;
    summary[0] = summary[1] = summary[2] = -1.0f;
    for (int32_t i = 0; i < max_sensors; ++i) {
        values[i] = 0.0f;
        memset(names + i * 8, 0, 8);
    }
    if (handle == 0) return 0;
    int rc = prism_smc_collect_temp_keys((io_connect_t)handle);
    if (rc != 0) return rc;
    io_connect_t connection = (io_connect_t)handle;

    int discover = prism_smc_live_handle != (uint32_t)handle || prism_smc_live_n == 0;
    int candidates[PRISM_SMC_MAX_TEMP_KEYS];
    int weights[PRISM_SMC_MAX_TEMP_KEYS];
    int candidate_n = 0;
    int stride_p = 1, stride_g = 1;
    if (discover) {
        prism_smc_live_n = 0;
        prism_smc_hot_n = 0;
        for (int i = 0; i < prism_smc_temp_count && prism_smc_live_n < PRISM_SMC_MAX_TEMP_KEYS; ++i) {
            float v = 0.0f;
            if (prism_smc_temp_read_one(connection, i, &v)) {
                prism_smc_live_idx[prism_smc_live_n++] = i;
                candidates[candidate_n] = i;
                weights[candidate_n] = 1;
                ++candidate_n;
            }
        }
        prism_smc_live_handle = (uint32_t)handle;
    } else {
        uint8_t picked[PRISM_SMC_MAX_TEMP_KEYS];
        memset(picked, 0, sizeof(picked));
        int n_p = 0, n_g = 0;
        for (int i = 0; i < prism_smc_live_n; ++i) {
            char kind = prism_smc_temp_keys[prism_smc_live_idx[i]][1];
            if (kind == 'p') ++n_p;
            else if (kind == 'g') ++n_g;
        }
        stride_p = n_p > 8 ? n_p / 8 : 1;
        stride_g = n_g > 8 ? n_g / 8 : 1;
        // Previous hottest sensors: keep tracking spikes between full scans.
        // Weight sampled P/G keys so the CPU/GPU averages still represent all
        // live sensors rather than over-weighting the E-core cluster.
        for (int i = 0; i < prism_smc_hot_n && candidate_n < PRISM_SMC_MAX_TEMP_KEYS; ++i) {
            int idx = prism_smc_hot_idx[i];
            if (idx >= 0 && idx < prism_smc_temp_count && !picked[idx]) {
                picked[idx] = 1;
                char kind = prism_smc_temp_keys[idx][1];
                candidates[candidate_n] = idx;
                weights[candidate_n] = (kind == 'p') ? stride_p : ((kind == 'g') ? stride_g : 1);
                ++candidate_n;
            }
        }
        int seen_p = 0, seen_g = 0;
        for (int i = 0; i < prism_smc_live_n; ++i) {
            int idx = prism_smc_live_idx[i];
            char kind = prism_smc_temp_keys[idx][1];
            int take = 0;
            if (kind == 'e') take = 1;
            else if (kind == 'p') { take = (seen_p % stride_p) == 0; ++seen_p; }
            else if (kind == 'g') { take = (seen_g % stride_g) == 0; ++seen_g; }
            if (take && !picked[idx] && candidate_n < PRISM_SMC_MAX_TEMP_KEYS) {
                picked[idx] = 1;
                candidates[candidate_n] = idx;
                weights[candidate_n] = (kind == 'p') ? stride_p : ((kind == 'g') ? stride_g : 1);
                ++candidate_n;
            }
        }
    }

    double cpu_sum = 0.0, gpu_sum = 0.0;
    int cpu_n = 0, gpu_n = 0;
    float max_temp = -1000.0f;
    float best_val[PRISM_SMC_MAX_TEMP_SENSORS];
    char best_key[PRISM_SMC_MAX_TEMP_SENSORS][5];
    int best_idx[PRISM_SMC_MAX_TEMP_SENSORS];
    int best_n = 0;
    for (int c = 0; c < candidate_n; ++c) {
        int i = candidates[c];
        float v = 0.0f;
        if (!prism_smc_temp_read_one(connection, i, &v)) continue;
        if (v > max_temp) max_temp = v;
        char kind = prism_smc_temp_keys[i][1];
        int weight = weights[c] > 0 ? weights[c] : 1;
        if (kind == 'p' || kind == 'e') { cpu_sum += (double)v * weight; cpu_n += weight; }
        else if (kind == 'g') { gpu_sum += (double)v * weight; gpu_n += weight; }
        int pos = 0;
        while (pos < best_n && best_val[pos] >= v) ++pos;
        if (pos < max_sensors) {
            int last = (best_n < max_sensors) ? best_n : max_sensors - 1;
            for (int j = last; j > pos; --j) {
                best_val[j] = best_val[j - 1];
                best_idx[j] = best_idx[j - 1];
                memcpy(best_key[j], best_key[j - 1], 5);
            }
            best_val[pos] = v;
            best_idx[pos] = i;
            memcpy(best_key[pos], prism_smc_temp_keys[i], 5);
            if (best_n < max_sensors) ++best_n;
        }
    }
    prism_smc_hot_n = 0;
    for (int i = 0; i < best_n; ++i) {
        prism_smc_hot_idx[prism_smc_hot_n++] = best_idx[i];
    }
    if (cpu_n > 0) summary[0] = (float)(cpu_sum / (double)cpu_n);
    if (gpu_n > 0) summary[1] = (float)(gpu_sum / (double)gpu_n);
    if (max_temp > -999.0f) summary[2] = max_temp;
    for (int i = 0; i < best_n; ++i) {
        values[i] = best_val[i];
        memcpy(names + i * 8, best_key[i], 4);
    }
    return best_n;
}

static int prism_smc_read_temp_candidate(io_connect_t connection, const char key[5], float *value) {
    float v = 0.0f;
    if (prism_smc_read_float_cached(connection, key, &v) != 0) return 0;
    if (!isfinite(v) || v < 10.0f || v > 125.0f) return 0;
    *value = v;
    return 1;
}

// Curated temperature rows with friendly types: 1=Efficiency core, 2=Performance
// core, 3=GPU, 4=SSD/NAND, 5=memory, 6=airflow, 7=Wi-Fi. The per-core row
// count follows the Mac's reported CPU topology (hw.perflevel0/1.logicalcpu):
// each available P/E sensor group becomes a core row, and when fewer sensor
// groups exist than cores (for example two E-cluster sensors sharing four E
// cores on M4 Pro/Max) the live groups are spread across the reported core
// count. Returns the row count.

static int32_t prism_sysctl_core_count(const char *name) {
    uint64_t v = 0;
    size_t len = sizeof(v);
    if (sysctlbyname(name, &v, &len, NULL, 0) != 0) return 0;
    if (len == 4) {
        uint32_t v32 = 0;
        memcpy(&v32, &v, 4);
        v = v32;
    }
    if (v > 64) v = 64;
    return (int32_t)v;
}

static void prism_host_core_counts(int32_t *p_cores, int32_t *e_cores) {
    int32_t p = prism_sysctl_core_count("hw.perflevel0.logicalcpu");
    int32_t e = prism_sysctl_core_count("hw.perflevel1.logicalcpu");
    if (p == 0 && e == 0) {
        int32_t total = prism_sysctl_core_count("hw.logicalcpu");
        if (total > 0) p = total;
    }
    *p_cores = p > 64 ? 64 : p;
    *e_cores = e > 64 ? 64 : e;
}

static void prism_smc_emit_core_rows(int32_t *n, int32_t max_rows, int32_t kind,
                                     int32_t cores, const float *vals, int live,
                                     int32_t *kinds, int32_t *indices, float *values) {
    if (cores <= 0) return;
    if (live <= 0) {
        // M4 P-core sensors can park at sentinel values (-4/0/2.5/4 C) while the
        // P-cluster is idle. Keep every logical core row with a no-data
        // placeholder; Blood fills it from the last good sample when available.
        for (int32_t i = 0; i < cores && *n < max_rows; ++i) {
            kinds[*n] = kind;
            indices[*n] = i + 1;
            values[*n] = -1000.0f;
            ++(*n);
        }
        return;
    }
    for (int32_t i = 0; i < cores && *n < max_rows; ++i) {
        int src = live >= cores ? (int)i : (int)(((int64_t)i * live) / cores);
        if (src >= live) src = live - 1;
        kinds[*n] = kind;
        indices[*n] = i + 1;
        values[*n] = vals[src];
        ++(*n);
    }
}

static int32_t prism_smc_read_temp_rows_sync(uint32_t handle, int32_t family, float gpu_avg,
                                 int32_t *kinds, int32_t *indices, float *values, int32_t max_rows) {
    if (kinds == NULL || indices == NULL || values == NULL || max_rows <= 0)
        return PRISM_SMC_ERR_INVALID;
    if (handle == 0) return 0;
    io_connect_t connection = (io_connect_t)handle;
    int32_t n = 0;
    int32_t p_cores = 0, e_cores = 0;
    prism_host_core_counts(&p_cores, &e_cores);

    // Airflow front/rear left/right (Pro/Max and some desktops).
    static const char *airflow_keys[] = { "TaFL", "TaFR", "TaRL", "TaRR", "TaLR", "TaLP", "TaRF", "TaLW", "TaRW" };
    double air_sum = 0.0;
    int air_n = 0;
    for (size_t i = 0; i < sizeof(airflow_keys) / sizeof(airflow_keys[0]); ++i) {
        float v = 0.0f;
        if (prism_smc_read_float_cached(connection, airflow_keys[i], &v) == 0 && isfinite(v) && v >= 5.0f && v <= 125.0f) {
            air_sum += v;
            ++air_n;
        }
    }
    // Some Apple Silicon desktops (e.g. M4 Mac mini) expose no TaF*/TaR*
    // airflow sensors; their ambient/airflow reading is Ta0p. Only fall back to
    // it when no dedicated airflow key answered so machines with real airflow
    // sensors keep their average unchanged.
    if (air_n == 0) {
        float v = 0.0f;
        if (prism_smc_read_float_cached(connection, "Ta0p", &v) == 0 && isfinite(v) && v >= 5.0f && v <= 125.0f) {
            air_sum = v;
            air_n = 1;
        }
    }
    if (air_n > 0 && n < max_rows) {
        kinds[n] = 6; indices[n] = 0; values[n] = (float)(air_sum / (double)air_n); ++n;
    }

    const PrismTempGroup *groups = NULL;
    size_t group_count = 0;
    switch (family) {
        case 1: groups = prism_temp_m1; group_count = sizeof(prism_temp_m1) / sizeof(prism_temp_m1[0]); break;
        case 2: groups = prism_temp_m2; group_count = sizeof(prism_temp_m2) / sizeof(prism_temp_m2[0]); break;
        case 3: groups = prism_temp_m3; group_count = sizeof(prism_temp_m3) / sizeof(prism_temp_m3[0]); break;
        case 4: groups = prism_temp_m4; group_count = sizeof(prism_temp_m4) / sizeof(prism_temp_m4[0]); break;
        case 5: groups = prism_temp_m5; group_count = sizeof(prism_temp_m5) / sizeof(prism_temp_m5[0]); break;
        default: break;
    }
    float e_vals[64];
    float p_vals[64];
    int e_live = 0, p_live = 0;
    for (size_t g = 0; g < group_count; ++g) {
        const PrismTempGroup *grp = &groups[g];
        float best = -1000.0f;
        int live = 0;
        for (int k = 0; k < (int)grp->count; ++k) {
            float v = 0.0f;
            if (prism_smc_read_temp_candidate(connection, grp->keys[k], &v)) {
                if (v > best) best = v;
                ++live;
            }
        }
        if (live <= 0) continue;
        if (grp->kind == 'E') {
            if (e_live < 64) e_vals[e_live++] = best;
        } else {
            if (p_live < 64) p_vals[p_live++] = best;
        }
    }
    if (p_cores == 0 && e_cores == 0) {
        // Unknown topology (for example an unusual VM): keep the live groups.
        for (int i = 0; i < e_live && n < max_rows; ++i) {
            kinds[n] = 1; indices[n] = i + 1; values[n] = e_vals[i]; ++n;
        }
        for (int i = 0; i < p_live && n < max_rows; ++i) {
            kinds[n] = 2; indices[n] = i + 1; values[n] = p_vals[i]; ++n;
        }
    } else {
        prism_smc_emit_core_rows(&n, max_rows, 1, e_cores, e_vals, e_live, kinds, indices, values);
        prism_smc_emit_core_rows(&n, max_rows, 2, p_cores, p_vals, p_live, kinds, indices, values);
    }
    if (gpu_avg > 0.0f && gpu_avg <= 125.0f && n < max_rows) {
        kinds[n] = 3; indices[n] = 0; values[n] = gpu_avg; ++n;
    }

    // Internal SSD / NAND: TH0x is the Apple Silicon NAND sensor.
    static const char *ssd_keys[] = { "TH0x", "TH0a", "TH0b", "TH0p" };
    for (size_t i = 0; i < sizeof(ssd_keys) / sizeof(ssd_keys[0]) && n < max_rows; ++i) {
        float v = 0.0f;
        if (prism_smc_read_temp_candidate(connection, ssd_keys[i], &v)) {
            kinds[n] = 4; indices[n] = 0; values[n] = v; ++n; break;
        }
    }
    // Memory proximity sensors (M4/M5: Tm0p/Tm1p/Tm2p; M1/M2: Tm0x triplets).
    static const char *mem_keys[] = { "Tm0p", "Tm1p", "Tm2p", "Tm00", "Tm02", "Tm04", "Tm08", "Tm0C", "Tm0B" };
    double mem_sum = 0.0;
    int mem_n = 0;
    for (size_t i = 0; i < sizeof(mem_keys) / sizeof(mem_keys[0]); ++i) {
        float v = 0.0f;
        if (prism_smc_read_temp_candidate(connection, mem_keys[i], &v)) { mem_sum += v; ++mem_n; }
    }
    if (mem_n > 0 && n < max_rows) {
        kinds[n] = 5; indices[n] = 0; values[n] = (float)(mem_sum / (double)mem_n); ++n;
    }
    // Wi-Fi / Bluetooth combo on Macs that expose TW0P.
    float wifi = 0.0f;
    if (prism_smc_read_temp_candidate(connection, "TW0P", &wifi) && n < max_rows) {
        kinds[n] = 7; indices[n] = 0; values[n] = wifi; ++n;
    }
    return n;
}

// --- Background SMC temperature refresh -------------------------------------
// Reading the ~100 temperature keys takes 12-20 ms; blocking the main/UI loop
// for that every second makes pointer movement and the fan slider stutter.
// While a surface is open Blood kicks one refresh just before entering the
// AppKit event pump; this worker reads the SMC during the sleep and the next
// Blood tick consumes the cache instantly. The temp I/O mutex also protects
// the rare immediate synchronous open refresh.
#define PRISM_ASYNC_MAX_SENSORS 16
static pthread_mutex_t g_prism_async_cache_lock = PTHREAD_MUTEX_INITIALIZER;
static pthread_mutex_t g_prism_temp_io_lock = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t g_prism_async_cond = PTHREAD_COND_INITIALIZER;
static pthread_cond_t g_prism_async_idle_cond = PTHREAD_COND_INITIALIZER;
static int g_prism_async_started = 0;
static int g_prism_async_pending = 0;
static int g_prism_async_active = 0;
static uint32_t g_prism_async_active_handle = 0;
static uint32_t g_prism_async_req_handle = 0;
static int32_t g_prism_async_req_family = 0;
static int32_t g_prism_async_req_rows = 1;
static uint64_t g_prism_async_epoch = 1;
static int g_prism_async_cache_thermal_valid = 0;
static int g_prism_async_cache_rows_valid = 0;
static int g_prism_async_cache_power_valid = 0;
static uint32_t g_prism_async_cache_handle = 0;
static int32_t g_prism_async_cache_family = -1;
static int32_t g_prism_cache_thermal_count = 0;
static float g_prism_cache_summary[3];
static float g_prism_cache_values[PRISM_ASYNC_MAX_SENSORS];
static char g_prism_cache_names[PRISM_ASYNC_MAX_SENSORS * 8];
static int32_t g_prism_cache_row_count = 0;
static int32_t g_prism_cache_kinds[64];
static int32_t g_prism_cache_indices[64];
static float g_prism_cache_row_values[64];
static float g_prism_cache_power[6];

static int32_t prism_smc_read_power_sync(uint32_t handle, float *out, int32_t max_values);

static void *prism_smc_async_worker(void *arg) {
    (void)arg;
    for (;;) {
        pthread_mutex_lock(&g_prism_async_cache_lock);
        while (!g_prism_async_pending) pthread_cond_wait(&g_prism_async_cond, &g_prism_async_cache_lock);
        uint32_t handle = g_prism_async_req_handle;
        int32_t family = g_prism_async_req_family;
        int32_t include_rows = g_prism_async_req_rows;
        uint64_t epoch = g_prism_async_epoch;
        g_prism_async_pending = 0;
        g_prism_async_active = 1;
        g_prism_async_active_handle = handle;
        pthread_mutex_unlock(&g_prism_async_cache_lock);

        float summary[3] = { -1.0f, -1.0f, -1.0f };
        float values[PRISM_ASYNC_MAX_SENSORS] = { 0 };
        char names[PRISM_ASYNC_MAX_SENSORS * 8] = { 0 };
        int32_t kinds[64], indices[64];
        float row_values[64];
        float power[6] = { 0 };
        int32_t tcount = -1;
        int32_t rcount = -1;
        int32_t power_rc = -1;
        if (handle != 0) {
            // The worker and main thread share the same SMC connection; IOKit
            // serializes user-client messages. The temp lock also excludes the
            // synchronous fallback temp read while the temp key/live caches are
            // shared. Main-thread fan/power/action calls do not touch them.
            pthread_mutex_lock(&g_prism_temp_io_lock);
            tcount = prism_smc_read_thermal_sync(handle, summary, values, names, 9);
            if (tcount >= 0 && include_rows != 0) {
                float gpu_avg = summary[1];
                rcount = prism_smc_read_temp_rows_sync(handle, family, gpu_avg, kinds, indices, row_values, 64);
            }
            power_rc = prism_smc_read_power_sync(handle, power, 6);
            pthread_mutex_unlock(&g_prism_temp_io_lock);
        }
        pthread_mutex_lock(&g_prism_async_cache_lock);
        if (epoch == g_prism_async_epoch) {
            if (tcount >= 0) {
                memset(g_prism_cache_values, 0, sizeof(g_prism_cache_values));
                memset(g_prism_cache_names, 0, sizeof(g_prism_cache_names));
                memcpy(g_prism_cache_summary, summary, sizeof(summary));
                int tc = tcount > 9 ? 9 : tcount;
                if (tc > PRISM_ASYNC_MAX_SENSORS) tc = PRISM_ASYNC_MAX_SENSORS;
                memcpy(g_prism_cache_values, values, (size_t)tc * sizeof(float));
                memcpy(g_prism_cache_names, names, (size_t)tc * 8);
                g_prism_cache_thermal_count = tc;
                g_prism_async_cache_handle = handle;
                g_prism_async_cache_family = family;
                g_prism_async_cache_thermal_valid = 1;
                if (include_rows != 0 && rcount >= 0) {
                    int rc = rcount > 64 ? 64 : rcount;
                    if (rc < 0) rc = 0;
                    memset(g_prism_cache_kinds, 0, sizeof(g_prism_cache_kinds));
                    memset(g_prism_cache_indices, 0, sizeof(g_prism_cache_indices));
                    memset(g_prism_cache_row_values, 0, sizeof(g_prism_cache_row_values));
                    memcpy(g_prism_cache_kinds, kinds, (size_t)rc * sizeof(int32_t));
                    memcpy(g_prism_cache_indices, indices, (size_t)rc * sizeof(int32_t));
                    memcpy(g_prism_cache_row_values, row_values, (size_t)rc * sizeof(float));
                    g_prism_cache_row_count = rc;
                    g_prism_async_cache_rows_valid = 1;
                }
            }
            if (power_rc == 0) {
                memcpy(g_prism_cache_power, power, sizeof(power));
                g_prism_async_cache_handle = handle;
                g_prism_async_cache_power_valid = 1;
            } else {
                g_prism_async_cache_power_valid = 0;
            }
        }
        g_prism_async_active = 0;
        g_prism_async_active_handle = 0;
        pthread_cond_broadcast(&g_prism_async_idle_cond);
        pthread_mutex_unlock(&g_prism_async_cache_lock);
    }
    return NULL;
}

int32_t prism_smc_async_kick(uint32_t handle, int32_t family, int32_t include_rows) {
    if (handle == 0) return -1;
    pthread_mutex_lock(&g_prism_async_cache_lock);
    if (!g_prism_async_started) {
        pthread_t thread;
        if (pthread_create(&thread, NULL, prism_smc_async_worker, NULL) != 0) {
            pthread_mutex_unlock(&g_prism_async_cache_lock);
            return -1;
        }
        pthread_detach(thread);
        g_prism_async_started = 1;
    }
    // Overwrite any queued (not yet started) request with the newest mode.
    g_prism_async_req_handle = handle;
    g_prism_async_req_family = family;
    g_prism_async_req_rows = include_rows;
    if (!g_prism_async_pending) {
        g_prism_async_pending = 1;
        pthread_cond_signal(&g_prism_async_cond);
    }
    pthread_mutex_unlock(&g_prism_async_cache_lock);
    return 0;
}

void prism_smc_async_invalidate(void) {
    pthread_mutex_lock(&g_prism_async_cache_lock);
    g_prism_async_epoch += 1;
    g_prism_async_cache_thermal_valid = 0;
    g_prism_async_cache_rows_valid = 0;
    g_prism_async_cache_power_valid = 0;
    g_prism_async_pending = 0;
    pthread_mutex_unlock(&g_prism_async_cache_lock);
}

int32_t prism_smc_read_thermal(uint32_t handle, float *summary, float *values,
                               char *names, int32_t max_sensors) {
    if (summary == NULL || values == NULL || names == NULL || max_sensors <= 0 || max_sensors > PRISM_SMC_MAX_TEMP_SENSORS)
        return PRISM_SMC_ERR_INVALID;
    int used_cache = 0;
    int32_t count = 0;
    pthread_mutex_lock(&g_prism_async_cache_lock);
    if (g_prism_async_cache_thermal_valid && g_prism_async_cache_handle == handle) {
        summary[0] = g_prism_cache_summary[0];
        summary[1] = g_prism_cache_summary[1];
        summary[2] = g_prism_cache_summary[2];
        for (int32_t i = 0; i < max_sensors; ++i) {
            values[i] = 0.0f;
            memset(names + i * 8, 0, 8);
        }
        count = g_prism_cache_thermal_count;
        if (count > max_sensors) count = max_sensors;
        for (int32_t i = 0; i < count; ++i) {
            values[i] = g_prism_cache_values[i];
            memcpy(names + i * 8, g_prism_cache_names + i * 8, 8);
        }
        used_cache = 1;
    }
    pthread_mutex_unlock(&g_prism_async_cache_lock);
    if (used_cache) return count;
    pthread_mutex_lock(&g_prism_temp_io_lock);
    count = prism_smc_read_thermal_sync(handle, summary, values, names, max_sensors);
    pthread_mutex_unlock(&g_prism_temp_io_lock);
    return count;
}

static int32_t prism_smc_read_temp_rows_cached(uint32_t handle, int32_t family, float gpu_avg,
                                               int32_t *kinds, int32_t *indices, float *values, int32_t max_rows) {
    pthread_mutex_lock(&g_prism_async_cache_lock);
    if (g_prism_async_cache_rows_valid && g_prism_async_cache_handle == handle && g_prism_async_cache_family == family) {
        int32_t count = g_prism_cache_row_count;
        if (count > max_rows) count = max_rows;
        for (int32_t i = 0; i < count; ++i) {
            kinds[i] = g_prism_cache_kinds[i];
            indices[i] = g_prism_cache_indices[i];
            values[i] = g_prism_cache_row_values[i];
        }
        pthread_mutex_unlock(&g_prism_async_cache_lock);
        return count;
    }
    pthread_mutex_unlock(&g_prism_async_cache_lock);
    pthread_mutex_lock(&g_prism_temp_io_lock);
    int32_t count = prism_smc_read_temp_rows_sync(handle, family, gpu_avg, kinds, indices, values, max_rows);
    pthread_mutex_unlock(&g_prism_temp_io_lock);
    return count;
}

int32_t prism_smc_read_temp_rows(uint32_t handle, int32_t family, float gpu_avg,
                                 int32_t *kinds, int32_t *indices, float *values, int32_t max_rows) {
    if (kinds == NULL || indices == NULL || values == NULL || max_rows <= 0)
        return PRISM_SMC_ERR_INVALID;
    return prism_smc_read_temp_rows_cached(handle, family, gpu_avg, kinds, indices, values, max_rows);
}

// Direct SMC power rails. Output order: PSTR system total W, PDTR DC-in W,
// VD0R adapter voltage V, ID0R adapter current A, PMVC memory rail W, PHPC
// heatpipe/SoC heat W. Returns 0 when at least one primary power key answered.
static int32_t prism_smc_read_power_sync(uint32_t handle, float *out, int32_t max_values) {
    if (out == NULL || max_values < 6) return PRISM_SMC_ERR_INVALID;
    for (int i = 0; i < 6; ++i) out[i] = 0.0f;
    if (handle == 0) return PRISM_SMC_ERR_UNAVAILABLE;
    io_connect_t connection = (io_connect_t)handle;
    static const char *keys[6] = { "PSTR", "PDTR", "VD0R", "ID0R", "PMVC", "PHPC" };
    float values[6] = { 0 };
    int ok[6] = { 0 };
    for (int i = 0; i < 6; ++i) {
        if (prism_smc_read_float(connection, keys[i], &values[i]) == 0) ok[i] = 1;
    }
    // Mac Studio can report 0 for PSTR/PDTR; PD0R is the DC-in fallback.
    float dc = values[1];
    if (dc <= 0.0f) {
        float pd0r = 0.0f;
        if (prism_smc_read_float(connection, "PD0R", &pd0r) == 0 && pd0r > 0.0f) dc = pd0r;
    }
    // Per-die SMC DRAM power keys PZD1..PZD9 match the system RAM power; PMVC
    // is absent or a different rail on several Apple Silicon machines.
    double ram_sum = 0.0;
    int ram_keys = 0;
    for (int die = 1; die <= 9; ++die) {
        char key[5] = { 'P', 'Z', 'D', (char)('0' + die), '\0' };
        float v = 0.0f;
        if (prism_smc_read_float(connection, key, &v) == 0) {
            ram_sum += v;
            ++ram_keys;
        }
    }
    out[0] = values[0];
    out[1] = dc;
    out[2] = values[2];
    out[3] = values[3];
    out[4] = ram_keys > 0 ? (float)ram_sum : values[4];
    out[5] = values[5];
    int any = ok[0] || ok[1] || ok[2] || ok[3] || ok[4] || ok[5] || ram_keys > 0 || dc > 0.0f;
    return any ? 0 : PRISM_SMC_ERR_KEY;
}

int32_t prism_smc_read_power(uint32_t handle, float *out, int32_t max_values) {
    if (out == NULL || max_values < 6) return PRISM_SMC_ERR_INVALID;
    if (handle == 0) return PRISM_SMC_ERR_UNAVAILABLE;
    int hit = 0;
    float cached[6];
    pthread_mutex_lock(&g_prism_async_cache_lock);
    if (g_prism_async_cache_power_valid && g_prism_async_cache_handle == handle) {
        memcpy(cached, g_prism_cache_power, sizeof(cached));
        hit = 1;
    }
    pthread_mutex_unlock(&g_prism_async_cache_lock);
    if (hit) {
        for (int i = 0; i < 6; ++i) out[i] = cached[i];
        return 0;
    }
    pthread_mutex_lock(&g_prism_temp_io_lock);
    int32_t rc = prism_smc_read_power_sync(handle, out, max_values);
    pthread_mutex_unlock(&g_prism_temp_io_lock);
    return rc;
}

static void prism_smc_aux_key(const char actual[5], char suffix[2], char out[5]) {
    out[0] = actual[0];
    out[1] = actual[1];
    out[2] = suffix[0];
    out[3] = suffix[1];
    out[4] = '\0';
}

// Fan mode key casing differs by machine/firmware: F0Md (M4 Macs) or F0md
// (M3 Ultra, M4 Max, M5). Probe both instead of assuming one spelling.
static int prism_smc_mode_key(io_connect_t connection, const char actual_key[5],
                              char mode_key[5], PrismSmcKeyInfo *mode_info) {
    prism_smc_aux_key(actual_key, (char[2]){ 'M', 'd' }, mode_key);
    if (prism_smc_read_key_info(connection, prism_smc_key_id(mode_key), mode_info) == 0 &&
        mode_info->data_size == 1) return 1;
    prism_smc_aux_key(actual_key, (char[2]){ 'm', 'd' }, mode_key);
    if (prism_smc_read_key_info(connection, prism_smc_key_id(mode_key), mode_info) == 0 &&
        mode_info->data_size == 1) return 1;
    mode_key[0] = '\0';
    return 0;
}

// M4 firmware starts in system mode (3) and rejects F0Md=1 with kSMCBadCommand
// until Ftst=1 is written and thermalmonitord yields control (3-6 seconds).
static int prism_smc_enter_manual(io_connect_t connection, const char mode_key[5],
                                  PrismSmcKeyInfo mode_info) {
    int rc = prism_smc_write_byte(connection, mode_key, 1);
    if (rc == 0) return 0;
    PrismSmcKeyInfo ftst_info;
    if (prism_smc_read_key_info(connection, prism_smc_key_id("Ftst"), &ftst_info) != 0 ||
        ftst_info.data_size != 1) {
        return rc;
    }
    if (prism_smc_write_byte(connection, "Ftst", 1) != 0) return rc;
    for (int attempt = 0; attempt < 120; ++attempt) {
        usleep(100000);
        uint8_t mode = 3;
        int read_rc = prism_smc_read_byte_value(connection, mode_key, mode_info, &mode);
        if (read_rc == 0 && mode == 1) return 0;
        // thermalmonitord drops the mode from 3 to 0 after Ftst=1; write then.
        if (read_rc != 0 || mode != 3) {
            if (prism_smc_write_byte(connection, mode_key, 1) == 0) return 0;
        }
    }
    return PRISM_SMC_ERR_KEY;
}

// Use the same readable, sorted fan list for reads and writes. Thus fan_index is
// the index returned by read_fans, not an assumed numeric suffix in the SMC key.
static int prism_smc_select_key(io_connect_t connection, int32_t fan_index, char selected[5]) {
    char keys[PRISM_SMC_MAX_FANS][5];
    int count = 0;
    int rc = prism_smc_collect_keys(connection, keys, &count);
    if (rc != 0) return rc;
    int valid = 0;
    for (int i = 0; i < count; ++i) {
        float ignored;
        if (prism_smc_read_float(connection, keys[i], &ignored) != 0) continue;
        if (valid == fan_index) {
            memcpy(selected, keys[i], 5);
            return 0;
        }
        ++valid;
    }
    return PRISM_SMC_ERR_INVALID;
}

// Open the AppleSMCKeysEndpoint child of AppleSMC. VMs and machines without SMC
// simply return handle 0; all IOKit objects are released on every path.
uint32_t prism_smc_open(void) {
    prism_smc_cache_handle = 0;
    prism_smc_cache_count = -1;
    prism_smc_temp_handle = 0;
    prism_smc_temp_count = -1;
    prism_smc_live_handle = 0;
    prism_smc_live_n = 0;
    prism_smc_hot_n = 0;
    prism_smc_info_cache_reset();
    // Intel Macs expose the writable AppleSMC user client directly. A candidate
    // is only accepted after a key-count read succeeds, so opening a service
    // that does not speak the keys-endpoint protocol falls through instead of
    // shadowing a working endpoint.
    io_service_t native = IOServiceGetMatchingService(kIOMainPortDefault,
                                                       IOServiceMatching("AppleSMC"));
    if (native != 0) {
        io_connect_t connection = 0;
        kern_return_t opened = IOServiceOpen(native, mach_task_self(), 0, &connection);
        IOObjectRelease(native);
        if (opened == KERN_SUCCESS && connection != 0) {
            uint32_t count = 0;
            if (prism_smc_key_count(connection, &count) == 0 && count > 0) return (uint32_t)connection;
            IOServiceClose(connection);
        }
    }

    // Some Apple Silicon machines expose the keys endpoint directly rather
    // than below an AppleSMC parent, so try the endpoint first.
    io_service_t direct = IOServiceGetMatchingService(kIOMainPortDefault,
                                                       IOServiceMatching("AppleSMCKeysEndpoint"));
    if (direct != 0) {
        io_connect_t connection = 0;
        kern_return_t opened = IOServiceOpen(direct, mach_task_self(), 0, &connection);
        IOObjectRelease(direct);
        if (opened == KERN_SUCCESS && connection != 0) {
            uint32_t count = 0;
            if (prism_smc_key_count(connection, &count) == 0 && count > 0) return (uint32_t)connection;
            IOServiceClose(connection);
        }
    }

    io_iterator_t iterator = 0;
    kern_return_t kr = IOServiceGetMatchingServices(kIOMainPortDefault,
                                                     IOServiceNameMatching("AppleSMC"), &iterator);
    if (kr != KERN_SUCCESS) return 0;
    io_connect_t connection = 0;
    io_service_t service;
    while ((service = IOIteratorNext(iterator)) != 0) {
        char name[128];
        if (IORegistryEntryGetName(service, name) == KERN_SUCCESS &&
            strcmp(name, "AppleSMCKeysEndpoint") == 0) {
            io_connect_t candidate = 0;
            if (IOServiceOpen(service, mach_task_self(), 0, &candidate) == KERN_SUCCESS &&
                candidate != 0) {
                uint32_t count = 0;
                if (prism_smc_key_count(candidate, &count) == 0 && count > 0) {
                    connection = candidate;
                    IOObjectRelease(service);
                    break;
                }
                IOServiceClose(candidate);
            }
        }
        IOObjectRelease(service);
    }
    IOObjectRelease(iterator);
    return connection != 0 ? (uint32_t)connection : 0;
}

void prism_smc_close(uint32_t handle) {
    if (handle != 0) {
        // Stop the background temperature/power worker from using this
        // connection, then wait for an in-flight read to finish before close.
        pthread_mutex_lock(&g_prism_async_cache_lock);
        g_prism_async_epoch += 1;
        g_prism_async_cache_thermal_valid = 0;
        g_prism_async_cache_rows_valid = 0;
        g_prism_async_cache_power_valid = 0;
        if (g_prism_async_pending && g_prism_async_req_handle == handle) g_prism_async_pending = 0;
        while (g_prism_async_active && g_prism_async_active_handle == handle) {
            pthread_cond_wait(&g_prism_async_idle_cond, &g_prism_async_cache_lock);
        }
        pthread_mutex_unlock(&g_prism_async_cache_lock);
        IOServiceClose((io_connect_t)handle);
        if (prism_smc_cache_handle == handle) {
            prism_smc_cache_handle = 0;
            prism_smc_cache_count = -1;
        }
        if (prism_smc_temp_handle == handle) {
            prism_smc_temp_handle = 0;
            prism_smc_temp_count = -1;
        }
    }
}

// Fills up to eight compacted fan entries. Actual RPM is required; a missing or
// unreadable target/max/min key produces 0.0f for that entry. `manual` is set to
// 1 when the fan exposes a writable-style F<n>md mode key. Handle 0 means no SMC
// and returns an empty list, while transport/layout errors return a negative code.
int32_t prism_smc_read_fans(uint32_t handle, float *actual, float *target,
                            float *max, float *min, int32_t *manual, int32_t max_fans) {
    if (max_fans < 0 || (max_fans > 0 && (actual == NULL || target == NULL || max == NULL || min == NULL || manual == NULL)))
        return PRISM_SMC_ERR_INVALID;
    if (max_fans > PRISM_SMC_MAX_FANS) max_fans = PRISM_SMC_MAX_FANS;
    for (int32_t i = 0; i < max_fans; ++i) {
        actual[i] = target[i] = max[i] = min[i] = 0.0f;
        manual[i] = 0;
    }
    if (handle == 0 || max_fans == 0) return 0;
    char keys[PRISM_SMC_MAX_FANS][5];
    int count = 0;
    int rc = prism_smc_collect_keys((io_connect_t)handle, keys, &count);
    if (rc != 0) return rc;
    int written = 0;
    for (int i = 0; i < count && written < max_fans; ++i) {
        float a, t, m, mn;
        int read_ok = 0;
        for (int attempt = 0; attempt < 2 && !read_ok; ++attempt) {
            if (prism_smc_read_float((io_connect_t)handle, keys[i], &a) == 0) read_ok = 1;
        }
        if (!read_ok) continue;
        char target_key[5], max_key[5], min_key[5];
        prism_smc_aux_key(keys[i], (char[2]){ 'T', 'g' }, target_key);
        prism_smc_aux_key(keys[i], (char[2]){ 'M', 'x' }, max_key);
        prism_smc_aux_key(keys[i], (char[2]){ 'M', 'n' }, min_key);
        if (prism_smc_read_float((io_connect_t)handle, target_key, &t) != 0) t = 0.0f;
        if (prism_smc_read_float((io_connect_t)handle, max_key, &m) != 0) m = 0.0f;
        if (prism_smc_read_float((io_connect_t)handle, min_key, &mn) != 0) mn = 0.0f;
        PrismSmcKeyInfo mode_info;
        char probed_mode_key[5];
        int has_mode = prism_smc_mode_key((io_connect_t)handle, keys[i], probed_mode_key, &mode_info);
        int manual_active = has_mode ? 0 : 1;
        if (has_mode) {
            uint8_t mode = 0;
            if (prism_smc_read_byte_value((io_connect_t)handle, probed_mode_key, mode_info, &mode) == 0) {
                manual_active = mode == 1 ? 1 : 0;
            }
        }
        actual[written] = a;
        target[written] = t;
        max[written] = m;
        min[written] = mn;
        manual[written] = manual_active;
        ++written;
    }
    return written;
}

static float prism_smc_clamp_for_key(io_connect_t connection, const char actual_key[5], float rpm) {
    float minimum = 0.0f, maximum = 0.0f;
    char key[5];
    prism_smc_aux_key(actual_key, (char[2]){ 'M', 'n' }, key);
    if (prism_smc_read_float(connection, key, &minimum) != 0) minimum = 0.0f;
    prism_smc_aux_key(actual_key, (char[2]){ 'M', 'x' }, key);
    if (prism_smc_read_float(connection, key, &maximum) != 0) maximum = 0.0f;
    // Hard safety floor: manual writes never go below 20% of the usable range
    // above the hardware minimum (the same floor as the Quiet preset). This
    // also protects the privileged helper and any future caller.
    float safe_minimum = minimum;
    if (maximum > minimum && maximum > 0.0f) {
        safe_minimum = minimum + (maximum - minimum) * 0.20f;
    }
    if (safe_minimum > 0.0f && rpm < safe_minimum) rpm = safe_minimum;
    if (maximum > 0.0f && rpm > maximum) rpm = maximum;
    return rpm;
}

// Restores automatic control for every readable fan. Safe to call repeatedly.
// Returns 0 when at least one fan was restored or none needed it.
int32_t prism_smc_restore_all_auto(uint32_t handle) {
    if (handle == 0) return PRISM_SMC_ERR_UNAVAILABLE;
    char keys[PRISM_SMC_MAX_FANS][5];
    int count = 0;
    int rc = prism_smc_collect_keys((io_connect_t)handle, keys, &count);
    if (rc != 0) return rc;
    int restored = 0;
    int failures = 0;
    for (int i = 0; i < count; ++i) {
        float ignored;
        if (prism_smc_read_float((io_connect_t)handle, keys[i], &ignored) != 0) continue;
        char mode_key[5], min_key[5], target_key[5];
        prism_smc_aux_key(keys[i], (char[2]){ 'M', 'n' }, min_key);
        prism_smc_aux_key(keys[i], (char[2]){ 'T', 'g' }, target_key);
        PrismSmcKeyInfo mode_info;
        int has_mode = prism_smc_mode_key((io_connect_t)handle, keys[i], mode_key, &mode_info);
        if (has_mode) {
            if (prism_smc_write_byte((io_connect_t)handle, mode_key, 0) == 0) ++restored;
            else ++failures;
        } else {
            float minimum = 0.0f;
            if (prism_smc_read_float((io_connect_t)handle, min_key, &minimum) == 0) {
                if (prism_smc_write_float((io_connect_t)handle, target_key, minimum) == 0) ++restored;
                else ++failures;
            }
        }
    }
    // Release the M4 diagnostic unlock only after every fan is back in auto.
    PrismSmcKeyInfo ftst_info;
    if (prism_smc_read_key_info((io_connect_t)handle, prism_smc_key_id("Ftst"), &ftst_info) == 0 &&
        ftst_info.data_size == 1) {
        (void)prism_smc_write_byte((io_connect_t)handle, "Ftst", 0);
    }
    return failures > 0 && restored == 0 ? PRISM_SMC_ERR_KEY : 0;
}

// Writes F<n>Tg for the selected readable fan. Returns 0 on success or a negative
// error for an invalid handle/index, a missing/read-only key, or an SMC failure.
int32_t prism_smc_set_target(uint32_t handle, int32_t fan_index, float rpm) {
    if (handle == 0) return PRISM_SMC_ERR_UNAVAILABLE;
    if (fan_index < 0 || fan_index >= PRISM_SMC_MAX_FANS || !isfinite(rpm))
        return PRISM_SMC_ERR_INVALID;
    char actual_key[5];
    int rc = prism_smc_select_key((io_connect_t)handle, fan_index, actual_key);
    if (rc != 0) return rc;
    if (rpm >= 0.0f) rpm = prism_smc_clamp_for_key((io_connect_t)handle, actual_key, rpm);
    char mode_key[5];
    PrismSmcKeyInfo mode_info;
    int has_manual_mode = prism_smc_mode_key((io_connect_t)handle, actual_key, mode_key, &mode_info);

    if (rpm < 0.0f) {
        if (has_manual_mode) return prism_smc_write_byte((io_connect_t)handle, mode_key, 0);
        // Machines without a manual-mode key use the minimum target to hand
        // control back to the firmware.
        char minimum_key[5];
        prism_smc_aux_key(actual_key, (char[2]){ 'M', 'n' }, minimum_key);
        float minimum = 0.0f;
        rc = prism_smc_read_float((io_connect_t)handle, minimum_key, &minimum);
        if (rc != 0) {
            rc = prism_smc_read_float((io_connect_t)handle, actual_key, &minimum);
            if (rc != 0) return rc;
        }
        rpm = minimum;
    } else if (has_manual_mode) {
        rc = prism_smc_enter_manual((io_connect_t)handle, mode_key, mode_info);
        if (rc != 0) return rc;
    }
    char target_key[5];
    prism_smc_aux_key(actual_key, (char[2]){ 'T', 'g' }, target_key);
    return prism_smc_write_float((io_connect_t)handle, target_key, rpm);
}
