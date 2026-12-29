// Temperature sensor key groups for Apple Silicon, derived from the
// public iSMC sensor map (github.com/dkorunic/iSMC, MIT) with stats
// (github.com/exelban/stats, MIT) for M2 E-cores. Each group lists the
// SMC keys backing one logical sensor row; only live keys are read.
// The runtime maps these groups onto the Mac's reported P/E logical core
// counts, spreading groups across cores when hardware shares a sensor
// between cores (e.g. M4 Pro/Max: two E-cluster groups for four E cores).
#ifndef PRISM_SMC_TEMPS_DATA_H
#define PRISM_SMC_TEMPS_DATA_H

#define PRISM_TEMP_MAX_GROUP_KEYS 10

typedef struct {
    char kind;
    unsigned char index;
    unsigned char count;
    char keys[PRISM_TEMP_MAX_GROUP_KEYS][5];
} PrismTempGroup;

static const PrismTempGroup prism_temp_m1[] = {
    { 'E', 1, 7, { "Tp08", "Tp09", "Tp0A", "Te0a", "Te0b", "Te0x", "Te0z" } },
    { 'E', 2, 7, { "Tp0S", "Tp0T", "Tp0U", "Te3a", "Te3b", "Te3x", "Te3z" } },
    { 'E', 3, 3, { "Tp28", "Tp29", "Tp2A" } },
    { 'E', 4, 3, { "Tp2S", "Tp2T", "Tp2U" } },
    { 'P', 1, 7, { "Tp00", "Tp01", "Tp02", "Tp2a", "Tp2b", "Tp2x", "Tp2z" } },
    { 'P', 2, 7, { "Tp04", "Tp05", "Tp06", "Tp3a", "Tp3b", "Tp3x", "Tp3z" } },
    { 'P', 3, 7, { "Tp0C", "Tp0D", "Tp0E", "Tp4a", "Tp4b", "Tp4x", "Tp4z" } },
    { 'P', 4, 7, { "Tp0G", "Tp0H", "Tp0I", "Tp5a", "Tp5b", "Tp5x", "Tp5z" } },
    { 'P', 5, 7, { "Tp0K", "Tp0L", "Tp0M", "Tp7a", "Tp7b", "Tp7x", "Tp7z" } },
    { 'P', 6, 7, { "Tp0O", "Tp0P", "Tp0Q", "Tp8a", "Tp8b", "Tp8x", "Tp8z" } },
    { 'P', 7, 7, { "Tp0W", "Tp0X", "Tp0Y", "Tp9a", "Tp9b", "Tp9x", "Tp9z" } },
    { 'P', 8, 3, { "Tp0a", "Tp0b", "Tp0c" } },
    { 'P', 9, 3, { "Tp20", "Tp21", "Tp22" } },
    { 'P', 10, 3, { "Tp24", "Tp25", "Tp26" } },
    { 'P', 11, 3, { "Tp2C", "Tp2D", "Tp2E" } },
    { 'P', 12, 3, { "Tp2G", "Tp2H", "Tp2I" } },
    { 'P', 13, 3, { "Tp2K", "Tp2L", "Tp2M" } },
    { 'P', 14, 3, { "Tp2O", "Tp2P", "Tp2Q" } },
    { 'P', 15, 3, { "Tp2W", "Tp2X", "Tp2Y" } },
    { 'P', 16, 3, { "Tp2a", "Tp2b", "Tp2c" } },
};

static const PrismTempGroup prism_temp_m2[] = {
    { 'E', 1, 1, { "Tp1h" } },
    { 'E', 2, 1, { "Tp1t" } },
    { 'E', 3, 1, { "Tp1p" } },
    { 'E', 4, 1, { "Tp1l" } },
    { 'P', 1, 3, { "Tp00", "Tp01", "Tp02" } },
    { 'P', 2, 3, { "Tp04", "Tp05", "Tp06" } },
    { 'P', 3, 3, { "Tp08", "Tp09", "Tp0A" } },
    { 'P', 4, 3, { "Tp0C", "Tp0D", "Tp0E" } },
    { 'P', 5, 3, { "Tp0W", "Tp0X", "Tp0Y" } },
    { 'P', 6, 3, { "Tp0a", "Tp0b", "Tp0c" } },
    { 'P', 7, 3, { "Tp0e", "Tp0f", "Tp0g" } },
    { 'P', 8, 3, { "Tp0i", "Tp0j", "Tp0k" } },
};

static const PrismTempGroup prism_temp_m3[] = {
    { 'E', 1, 4, { "Te04", "Te05", "Te0P", "Te06" } },
    { 'E', 2, 7, { "Te0K", "Te0L", "Te0S", "Te0M", "Te0G", "Te0H", "Te0I" } },
    { 'E', 3, 4, { "Te0R", "Te0S", "Te0U", "Te0T" } },
    { 'P', 1, 6, { "Tp04", "Tp05", "Tp06", "Tp00", "Tp01", "Tp02" } },
    { 'P', 2, 6, { "Tp0C", "Tp0D", "Tp0E", "Tp04", "Tp05", "Tp06" } },
    { 'P', 3, 6, { "Tp0K", "Tp0L", "Tp0M", "Tp08", "Tp09", "Tp0A" } },
    { 'P', 4, 6, { "Tp0R", "Tp0S", "Tp0T", "Tp0C", "Tp0D", "Tp0E" } },
    { 'P', 5, 6, { "Tp0U", "Tp0V", "Tp0W", "Tp0G", "Tp0H", "Tp0I" } },
    { 'P', 6, 6, { "Tp0a", "Tp0b", "Tp0c", "Tp0K", "Tp0L", "Tp0M" } },
    { 'P', 7, 6, { "Tp0g", "Tp0h", "Tp0i", "Tp0O", "Tp0P", "Tp0Q" } },
    { 'P', 8, 6, { "Tp0m", "Tp0n", "Tp0o", "Tp0S", "Tp0T", "Tp0U" } },
    { 'P', 9, 6, { "Tp16", "Tp17", "Tp18", "Tp0W", "Tp0X", "Tp0Y" } },
    { 'P', 10, 6, { "Tp1E", "Tp1F", "Tp1G", "Tp0a", "Tp0b", "Tp0c" } },
    { 'P', 11, 6, { "Tp1I", "Tp1J", "Tp1K", "Tp0e", "Tp0f", "Tp0g" } },
    { 'P', 12, 6, { "Tp1Q", "Tp1R", "Tp1S", "Tp0i", "Tp0j", "Tp0k" } },
    { 'P', 13, 3, { "Tp0m", "Tp0n", "Tp0o" } },
    { 'P', 14, 3, { "Tp0q", "Tp0r", "Tp0s" } },
    { 'P', 15, 3, { "Tp0u", "Tp0v", "Tp0w" } },
    { 'P', 16, 3, { "Tp0y", "Tp0z", "Tp10" } },
};

static const PrismTempGroup prism_temp_m4[] = {
    { 'E', 1, 3, { "Te04", "Te05", "Te06" } },
    { 'E', 2, 3, { "Te0R", "Te0S", "Te0T" } },
    { 'E', 3, 3, { "Te08", "Te09", "Te0A" } },
    { 'E', 4, 3, { "Te0G", "Te0H", "Te0I" } },
    { 'P', 1, 9, { "Tp1i", "Tp1j", "Tp1k", "Tp00", "Tp01", "Tp02", "Tp0U", "Tp0V", "Tp0W" } },
    { 'P', 2, 9, { "Tp1m", "Tp1n", "Tp1o", "Tp04", "Tp05", "Tp06", "Tp0X", "Tp0Y", "Tp0Z" } },
    { 'P', 3, 9, { "Tp1q", "Tp1t", "Tp1u", "Tp08", "Tp09", "Tp0A", "Tp0a", "Tp0b", "Tp0c" } },
    { 'P', 4, 9, { "Tp1v", "Tp1w", "Tp1x", "Tp0C", "Tp0D", "Tp0E", "Tp0d", "Tp0e", "Tp0f" } },
    { 'P', 5, 6, { "Tp1y", "Tp1z", "Tp20", "Tp0G", "Tp0H", "Tp0I" } },
    { 'P', 6, 6, { "Tp21", "Tp22", "Tp23", "Tp0K", "Tp0L", "Tp0M" } },
    { 'P', 7, 6, { "Tp24", "Tp25", "Tp26", "Tp0O", "Tp0P", "Tp0Q" } },
    { 'P', 8, 6, { "Tp27", "Tp28", "Tp29", "Tp0S", "Tp0T", "Tp0U" } },
    { 'P', 9, 6, { "Tp2A", "Tp2B", "Tp2C", "Tp0W", "Tp0X", "Tp0Y" } },
    { 'P', 10, 6, { "Tp2D", "Tp2E", "Tp2G", "Tp0a", "Tp0b", "Tp0c" } },
    { 'P', 11, 6, { "Tp0d", "Tp0e", "Tp0f", "Tp2I", "Tp2J", "Tp2K" } },
    { 'P', 12, 6, { "Tp0g", "Tp0i", "Tp0k", "Tp2L", "Tp2M", "Tp2N" } },
};

static const PrismTempGroup prism_temp_m5[] = {
    { 'E', 1, 1, { "Te04" } },
    { 'E', 2, 1, { "Te08" } },
    { 'E', 3, 1, { "Te0C" } },
    { 'E', 4, 1, { "Te0R" } },
    { 'P', 1, 1, { "Tp00" } },
    { 'P', 2, 1, { "Tp04" } },
    { 'P', 3, 1, { "Tp0C" } },
    { 'P', 4, 1, { "Tp0G" } },
};

#endif
