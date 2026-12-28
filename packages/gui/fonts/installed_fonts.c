#include <fontconfig/fontconfig.h>
#include <stdint.h>
#include <string.h>

#define FAMILY_LIMIT 256u

static int fontconfig_weight(uint32_t weight) {
    static const int weights[] = { FC_WEIGHT_REGULAR, FC_WEIGHT_MEDIUM, FC_WEIGHT_SEMIBOLD, FC_WEIGHT_BOLD };
    return weights[weight < 4u ? weight : 3u];
}

static FcPattern *best_match(const char *family, uint32_t weight) {
    FcPattern *wanted = FcPatternCreate();
    if (!wanted) return NULL;
    FcPatternAddString(wanted, FC_FAMILY, (const FcChar8 *)family);
    FcPatternAddInteger(wanted, FC_WEIGHT, fontconfig_weight(weight));
    FcConfigSubstitute(NULL, wanted, FcMatchPattern);
    FcDefaultSubstitute(wanted);
    FcResult result = FcResultNoMatch;
    FcPattern *match = FcFontMatch(NULL, wanted, &result);
    FcPatternDestroy(wanted);
    return match;
}

uint64_t vlad_font_file(const uint8_t *family, size_t family_length, uint32_t weight, uint8_t *path, size_t path_room) {
    char name[FAMILY_LIMIT];
    if (family_length == 0 || family_length >= sizeof name) return 0;
    memcpy(name, family, family_length);
    name[family_length] = 0;
    FcPattern *match = best_match(name, weight);
    if (!match) return 0;
    FcChar8 *file = NULL;
    size_t length = FcPatternGetString(match, FC_FILE, 0, &file) == FcResultMatch ? strlen((const char *)file) : 0;
    if (length > path_room) length = 0;
    if (length > 0) memcpy(path, file, length);
    FcPatternDestroy(match);
    return length;
}
