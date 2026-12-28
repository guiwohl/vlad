#include <fontconfig/fontconfig.h>
#include <stdint.h>
#include <string.h>

#define FAMILY_LIMIT 256u

static int fontconfig_weight(uint32_t weight) {
    static const int weights[] = { FC_WEIGHT_REGULAR, FC_WEIGHT_MEDIUM, FC_WEIGHT_SEMIBOLD, FC_WEIGHT_BOLD };
    return weights[weight < 4u ? weight : 3u];
}

typedef enum { ALIAS_AS_CONFIGURED, FAMILY_AS_INSTALLED } Lookup;

static FcPattern *best_match(const char *family, uint32_t weight, Lookup lookup) {
    FcPattern *wanted = FcPatternCreate();
    if (!wanted) return NULL;
    FcPatternAddString(wanted, FC_FAMILY, (const FcChar8 *)family);
    FcPatternAddInteger(wanted, FC_WEIGHT, fontconfig_weight(weight));
    if (lookup == ALIAS_AS_CONFIGURED) FcConfigSubstitute(NULL, wanted, FcMatchPattern);
    FcDefaultSubstitute(wanted);
    FcResult result = FcResultNoMatch;
    FcPattern *match = FcFontMatch(NULL, wanted, &result);
    FcPatternDestroy(wanted);
    return match;
}

static int is_of_family(FcPattern *face, const char *family) {
    FcChar8 *name = NULL;
    for (int i = 0; FcPatternGetString(face, FC_FAMILY, i, &name) == FcResultMatch; i++) {
        if (FcStrCmpIgnoreCase(name, (const FcChar8 *)family) == 0) return 1;
    }
    return 0;
}

static uint64_t write_file_of(FcPattern *face, uint8_t *path, size_t path_room) {
    FcChar8 *file = NULL;
    if (FcPatternGetString(face, FC_FILE, 0, &file) != FcResultMatch) return 0;
    size_t length = strlen((const char *)file);
    if (length > path_room) return 0;
    memcpy(path, file, length);
    return length;
}

static uint64_t find_file(
    const uint8_t *family, size_t family_length, uint32_t weight, uint8_t *path, size_t path_room, Lookup lookup
) {
    char name[FAMILY_LIMIT];
    if (family_length == 0 || family_length >= sizeof name) return 0;
    memcpy(name, family, family_length);
    name[family_length] = 0;
    FcPattern *match = best_match(name, weight, lookup);
    if (!match) return 0;
    int is_wanted = lookup == ALIAS_AS_CONFIGURED || is_of_family(match, name);
    uint64_t length = is_wanted ? write_file_of(match, path, path_room) : 0;
    FcPatternDestroy(match);
    return length;
}

uint64_t vlad_font_file_of_alias(const uint8_t *alias, size_t alias_length, uint32_t weight, uint8_t *path, size_t path_room) {
    return find_file(alias, alias_length, weight, path, path_room, ALIAS_AS_CONFIGURED);
}

uint64_t vlad_font_file_of_family(const uint8_t *family, size_t family_length, uint32_t weight, uint8_t *path, size_t path_room) {
    return find_file(family, family_length, weight, path, path_room, FAMILY_AS_INSTALLED);
}
