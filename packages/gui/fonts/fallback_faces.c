#define _GNU_SOURCE
#define FT_Get_Char_Index freetype_declared_get_char_index
#define FT_Load_Glyph freetype_declared_load_glyph
#include <ft2build.h>
#include FT_FREETYPE_H
#undef FT_Get_Char_Index
#undef FT_Load_Glyph
#define hb_shape harfbuzz_declared_shape
#include <hb.h>
#include <hb-ft.h>
#undef hb_shape
#include <dlfcn.h>
#include <fontconfig/fontconfig.h>
#include <math.h>
#include <pthread.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#if !HB_VERSION_ATLEAST(10, 4, 0)
#define hb_ft_font_get_ft_face hb_ft_font_get_face
#endif

#define FALLBACK_LIMIT 254u
#define REMEMBERED_CHARACTERS 4096u
#define GLYPH_INDEX_BITS 16u
#define GLYPH_INDEX_MASK 0xFFFFu
#define NO_FALLBACK 0u

typedef FT_UInt (*GetCharIndex)(FT_Face, FT_ULong);
typedef FT_Error (*LoadGlyph)(FT_Face, FT_UInt, FT_Int32);
typedef void (*Shape)(hb_font_t *, hb_buffer_t *, const hb_feature_t *, unsigned int);

typedef struct {
    const char *path;
    int index;
    const FcCharSet *characters;
    bool coloured;
    bool nerd_font;
    bool icons;
} InstalledFace;

typedef struct {
    uint32_t character;
    uint32_t fallback;
} RememberedCharacter;

typedef struct {
    FT_Face faces[FALLBACK_LIMIT];
    uint8_t *coverage;
    size_t coverage_capacity;
} OpenFallbacks;

static pthread_once_t start_once = PTHREAD_ONCE_INIT;
static pthread_mutex_t choice_lock = PTHREAD_MUTEX_INITIALIZER;
static GetCharIndex freetype_get_char_index;
static LoadGlyph freetype_load_glyph;
static Shape harfbuzz_shape;
static FcFontSet *installed_set;
static InstalledFace *installed;
static size_t installed_count;
static size_t chosen[FALLBACK_LIMIT];
static uint32_t chosen_count;
static RememberedCharacter remembered[REMEMBERED_CHARACTERS];

static void *require_function(const char *name) {
    void *address = dlsym(RTLD_NEXT, name);
    if (!address) {
        fprintf(stderr, "vlad fonts: no library has %s\n", name);
        abort();
    }
    return address;
}

static bool family_contains(FcPattern *face, const char *words) {
    FcChar8 *family = NULL;
    for (int i = 0; FcPatternGetString(face, FC_FAMILY, i, &family) == FcResultMatch; i++) {
        if (strstr((const char *)family, words)) return true;
    }
    return false;
}

static bool describe_face(FcPattern *face, InstalledFace *described) {
    FcChar8 *path = NULL;
    FcCharSet *characters = NULL;
    FcBool coloured = FcFalse;
    FcBool scalable = FcFalse;
    int index = 0;
    if (FcPatternGetString(face, FC_FILE, 0, &path) != FcResultMatch) return false;
    if (FcPatternGetCharSet(face, FC_CHARSET, 0, &characters) != FcResultMatch) return false;
    FcPatternGetInteger(face, FC_INDEX, 0, &index);
    FcPatternGetBool(face, FC_COLOR, 0, &coloured);
    FcPatternGetBool(face, FC_SCALABLE, 0, &scalable);
    if (!coloured && !scalable) return false;
    bool nerd_font = family_contains(face, "Nerd Font");
    *described = (InstalledFace){
        .path = (const char *)path,
        .index = index,
        .characters = characters,
        .coloured = coloured,
        .nerd_font = nerd_font,
        .icons = nerd_font || family_contains(face, "Font Awesome") || family_contains(face, "Material"),
    };
    return true;
}

static void list_installed_faces(void) {
    FcPattern *wanted = FcPatternCreate();
    if (!wanted) return;
    FcPatternAddString(wanted, FC_FAMILY, (const FcChar8 *)"sans-serif");
    FcPatternAddInteger(wanted, FC_WEIGHT, FC_WEIGHT_REGULAR);
    FcConfigSubstitute(NULL, wanted, FcMatchPattern);
    FcDefaultSubstitute(wanted);
    FcResult result = FcResultNoMatch;
    installed_set = FcFontSort(NULL, wanted, FcFalse, NULL, &result);
    FcPatternDestroy(wanted);
    if (!installed_set) return;
    installed = calloc((size_t)installed_set->nfont, sizeof(InstalledFace));
    if (!installed) return;
    for (int i = 0; i < installed_set->nfont; i++) {
        if (describe_face(installed_set->fonts[i], &installed[installed_count])) installed_count++;
    }
}

static void start(void) {
    freetype_get_char_index = (GetCharIndex)require_function("FT_Get_Char_Index");
    freetype_load_glyph = (LoadGlyph)require_function("FT_Load_Glyph");
    harfbuzz_shape = (Shape)require_function("hb_shape");
    list_installed_faces();
}

static bool is_private_use(uint32_t character) {
    return (character >= 0xE000u && character <= 0xF8FFu) || character >= 0xF0000u;
}

static bool is_pictograph(uint32_t character) { return character >= 0x1F000u && character < 0x20000u; }

typedef bool (*FacePreference)(const InstalledFace *);

static bool prefers_nerd_fonts(const InstalledFace *face) { return face->nerd_font && !face->coloured; }
static bool prefers_pictures(const InstalledFace *face) { return face->coloured; }
static bool prefers_lettering(const InstalledFace *face) { return !face->coloured && !face->icons; }
static bool prefers_outlines(const InstalledFace *face) { return !face->coloured; }
static bool accepts_any(const InstalledFace *face) { (void)face; return true; }

static size_t first_face_with(uint32_t character, FacePreference preference) {
    for (size_t i = 0; i < installed_count; i++) {
        if (preference(&installed[i]) && FcCharSetHasChar(installed[i].characters, character)) return i;
    }
    return installed_count;
}

static size_t best_face_for(uint32_t character) {
    FacePreference wanted = prefers_lettering;
    if (is_private_use(character)) wanted = prefers_nerd_fonts;
    if (is_pictograph(character)) wanted = prefers_pictures;
    size_t face = first_face_with(character, wanted);
    if (face == installed_count) face = first_face_with(character, prefers_outlines);
    if (face == installed_count) face = first_face_with(character, accepts_any);
    return face;
}

static uint32_t number_chosen_face(size_t face) {
    for (uint32_t i = 0; i < chosen_count; i++) {
        if (chosen[i] == face) return i + 1u;
    }
    if (chosen_count == FALLBACK_LIMIT) return NO_FALLBACK;
    chosen[chosen_count] = face;
    return ++chosen_count;
}

static uint32_t fallback_for(uint32_t character) {
    pthread_mutex_lock(&choice_lock);
    RememberedCharacter *memory = &remembered[character % REMEMBERED_CHARACTERS];
    if (memory->character != character) {
        size_t face = best_face_for(character);
        memory->character = character;
        memory->fallback = face == installed_count ? NO_FALLBACK : number_chosen_face(face);
    }
    uint32_t fallback = memory->fallback;
    pthread_mutex_unlock(&choice_lock);
    return fallback;
}

static void close_fallbacks(void *object) {
    FT_Face face = object;
    OpenFallbacks *open = face->generic.data;
    for (uint32_t i = 0; i < FALLBACK_LIMIT; i++) {
        if (open->faces[i]) FT_Done_Face(open->faces[i]);
    }
    free(open->coverage);
    free(open);
    face->generic.data = NULL;
}

static OpenFallbacks *open_fallbacks_of(FT_Face face) {
    if (face->generic.finalizer == close_fallbacks) return face->generic.data;
    if (face->generic.data) return NULL;
    OpenFallbacks *open = calloc(1, sizeof(OpenFallbacks));
    if (!open) return NULL;
    face->generic.data = open;
    face->generic.finalizer = close_fallbacks;
    return open;
}

static FT_F26Dot6 character_size(FT_Face face) {
    if (!FT_IS_SCALABLE(face)) return (FT_F26Dot6)face->size->metrics.y_ppem * 64;
    return FT_MulFix(face->units_per_EM, face->size->metrics.x_scale);
}

static bool select_largest_strike(FT_Face face) {
    int largest = 0;
    for (int i = 1; i < face->num_fixed_sizes; i++) {
        if (face->available_sizes[i].y_ppem > face->available_sizes[largest].y_ppem) largest = i;
    }
    return FT_Select_Size(face, largest) == 0;
}

static FT_Face open_fallback(FT_Face face, uint32_t fallback) {
    OpenFallbacks *open = open_fallbacks_of(face);
    if (!open) return NULL;
    FT_Face *slot = &open->faces[fallback - 1u];
    if (!*slot) {
        pthread_mutex_lock(&choice_lock);
        InstalledFace wanted = installed[chosen[fallback - 1u]];
        pthread_mutex_unlock(&choice_lock);
        if (FT_New_Face(face->glyph->library, wanted.path, wanted.index, slot) != 0) return NULL;
    }
    bool sized = FT_IS_SCALABLE(*slot)
        ? FT_Set_Char_Size(*slot, 0, character_size(face), 72, 72) == 0
        : FT_HAS_FIXED_SIZES(*slot) && select_largest_strike(*slot);
    return sized ? *slot : NULL;
}

static uint32_t coverage_of(const uint8_t *premultiplied) {
    uint32_t light = (premultiplied[2] * 54u + premultiplied[1] * 183u + premultiplied[0] * 19u) >> 8;
    uint32_t opacity = premultiplied[3];
    return opacity - (light * 5u >> 3);
}

static uint8_t averaged_coverage(const FT_Bitmap *source, float ratio, uint32_t column, uint32_t row) {
    uint32_t left = (uint32_t)((float)column / ratio);
    uint32_t top = (uint32_t)((float)row / ratio);
    uint32_t right = (uint32_t)ceilf((float)(column + 1u) / ratio);
    uint32_t bottom = (uint32_t)ceilf((float)(row + 1u) / ratio);
    if (right > source->width) right = source->width;
    if (bottom > source->rows) bottom = source->rows;
    uint32_t total = 0, count = 0;
    for (uint32_t y = top; y < bottom; y++) {
        const uint8_t *line = source->buffer + (ptrdiff_t)y * source->pitch;
        for (uint32_t x = left; x < right; x++, count++) total += coverage_of(line + x * 4u);
    }
    return count ? (uint8_t)(total / count) : 0u;
}

static bool reserve_coverage(OpenFallbacks *open, size_t needed) {
    if (needed <= open->coverage_capacity) return true;
    uint8_t *grown = realloc(open->coverage, needed);
    if (!grown) return false;
    open->coverage = grown;
    open->coverage_capacity = needed;
    return true;
}

static FT_Error place_picture(FT_Face face, FT_GlyphSlot picture, float ratio) {
    OpenFallbacks *open = face->generic.data;
    const FT_Bitmap *source = &picture->bitmap;
    if (source->pixel_mode != FT_PIXEL_MODE_BGRA || source->pitch < 0) return FT_Err_Invalid_Pixel_Size;
    uint32_t width = (uint32_t)ceilf((float)source->width * ratio);
    uint32_t height = (uint32_t)ceilf((float)source->rows * ratio);
    if (!reserve_coverage(open, (size_t)width * height)) return FT_Err_Out_Of_Memory;
    for (uint32_t row = 0; row < height; row++) {
        for (uint32_t column = 0; column < width; column++) {
            open->coverage[(size_t)row * width + column] = averaged_coverage(source, ratio, column, row);
        }
    }
    FT_GlyphSlot slot = face->glyph;
    slot->format = FT_GLYPH_FORMAT_BITMAP;
    slot->bitmap = (FT_Bitmap){
        .rows = height,
        .width = width,
        .pitch = (int)width,
        .buffer = open->coverage,
        .num_grays = 256,
        .pixel_mode = FT_PIXEL_MODE_GRAY,
    };
    slot->bitmap_left = (FT_Int)lroundf((float)picture->bitmap_left * ratio);
    slot->bitmap_top = (FT_Int)lroundf((float)picture->bitmap_top * ratio);
    slot->advance.x = lroundf((float)picture->advance.x * ratio);
    return 0;
}

static void place_outline(FT_GlyphSlot slot, FT_GlyphSlot outline) {
    slot->format = outline->format;
    slot->outline = outline->outline;
    slot->metrics = outline->metrics;
    slot->advance = outline->advance;
    slot->linearHoriAdvance = outline->linearHoriAdvance;
    slot->linearVertAdvance = outline->linearVertAdvance;
    slot->lsb_delta = outline->lsb_delta;
    slot->rsb_delta = outline->rsb_delta;
}

static FT_Error load_fallback_glyph(FT_Face face, uint32_t fallback, FT_UInt glyph, FT_Int32 flags) {
    FT_Error error = freetype_load_glyph(face, 0, flags);
    if (error) return error;
    FT_Face source = open_fallback(face, fallback);
    if (!source) return FT_Err_Cannot_Open_Resource;
    if (!FT_IS_SCALABLE(source)) {
        error = freetype_load_glyph(source, glyph, FT_LOAD_COLOR);
        if (error) return error;
        float ratio = (float)character_size(face) / ((float)source->size->metrics.y_ppem * 64.0f);
        return place_picture(face, source->glyph, ratio);
    }
    FT_Matrix matrix;
    FT_Vector offset;
    FT_Get_Transform(face, &matrix, &offset);
    FT_Set_Transform(source, &matrix, &offset);
    error = freetype_load_glyph(source, glyph, flags);
    if (error) return error;
    place_outline(face->glyph, source->glyph);
    return 0;
}

__attribute__((visibility("hidden"))) FT_UInt FT_Get_Char_Index(FT_Face face, FT_ULong character) {
    pthread_once(&start_once, start);
    FT_UInt own = freetype_get_char_index(face, character);
    if (own != 0 || character < 0x80u) return own;
    uint32_t fallback = fallback_for((uint32_t)character);
    if (fallback == NO_FALLBACK) return 0;
    FT_Face source = open_fallback(face, fallback);
    FT_UInt glyph = source ? freetype_get_char_index(source, character) : 0;
    return glyph == 0 || glyph > GLYPH_INDEX_MASK ? 0 : (fallback << GLYPH_INDEX_BITS) | glyph;
}

__attribute__((visibility("hidden"))) FT_Error FT_Load_Glyph(FT_Face face, FT_UInt glyph, FT_Int32 flags) {
    pthread_once(&start_once, start);
    uint32_t fallback = glyph >> GLYPH_INDEX_BITS;
    if (fallback == NO_FALLBACK) return freetype_load_glyph(face, glyph, flags);
    return load_fallback_glyph(face, fallback, glyph & GLYPH_INDEX_MASK, flags);
}

typedef struct {
    uint32_t character;
    uint32_t cluster;
} WrittenCharacter;

static bool leaves_ascii(const hb_glyph_info_t *infos, unsigned int count) {
    for (unsigned int i = 0; i < count; i++) {
        if (infos[i].codepoint >= 0x80u) return true;
    }
    return false;
}

static uint32_t character_at(const WrittenCharacter *written, unsigned int count, uint32_t cluster) {
    unsigned int low = 0, high = count;
    while (low < high) {
        unsigned int middle = low + (high - low) / 2u;
        if (written[middle].cluster < cluster) low = middle + 1u;
        else high = middle;
    }
    return low < count ? written[low].character : 0u;
}

static hb_position_t advance_of(FT_Face face) {
    FT_GlyphSlot glyph = face->glyph;
    if (glyph->format != FT_GLYPH_FORMAT_OUTLINE) return (hb_position_t)glyph->advance.x;
    FT_Pos right_edge = glyph->metrics.horiBearingX + glyph->metrics.width;
    return (hb_position_t)(right_edge > glyph->advance.x ? right_edge : glyph->advance.x);
}

static void fill_missing_glyphs(FT_Face face, hb_buffer_t *buffer, const WrittenCharacter *written, unsigned int written_count) {
    unsigned int count = 0;
    hb_glyph_info_t *infos = hb_buffer_get_glyph_infos(buffer, &count);
    hb_glyph_position_t *positions = hb_buffer_get_glyph_positions(buffer, &count);
    for (unsigned int i = 0; i < count; i++) {
        if (infos[i].codepoint != 0) continue;
        FT_UInt glyph = FT_Get_Char_Index(face, character_at(written, written_count, infos[i].cluster));
        if (glyph == 0 || FT_Load_Glyph(face, glyph, FT_LOAD_DEFAULT | FT_LOAD_TARGET_LIGHT) != 0) continue;
        infos[i].codepoint = glyph;
        positions[i].x_advance = advance_of(face);
    }
}

__attribute__((visibility("hidden"))) void hb_shape(
    hb_font_t *font, hb_buffer_t *buffer, const hb_feature_t *features, unsigned int feature_count
) {
    pthread_once(&start_once, start);
    unsigned int count = 0;
    const hb_glyph_info_t *infos = hb_buffer_get_glyph_infos(buffer, &count);
    FT_Face face = hb_ft_font_get_ft_face(font);
    WrittenCharacter *written = face && leaves_ascii(infos, count) ? malloc(count * sizeof(WrittenCharacter)) : NULL;
    for (unsigned int i = 0; written && i < count; i++) {
        written[i] = (WrittenCharacter){ .character = infos[i].codepoint, .cluster = infos[i].cluster };
    }
    harfbuzz_shape(font, buffer, features, feature_count);
    if (written) fill_missing_glyphs(face, buffer, written, count);
    free(written);
}
