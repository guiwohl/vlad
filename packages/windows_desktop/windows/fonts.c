#include <windows.h>
#include <stdint.h>
#include <string.h>

typedef struct {
    uint8_t *into;
    uint64_t room;
    uint64_t length;
} Listing;

static void write_down(Listing *listing, const char *text, uint64_t length) {
    if (listing->length + length <= listing->room) memcpy(listing->into + listing->length, text, length);
    listing->length += length;
}

static int CALLBACK list_family(const LOGFONTW *font, const TEXTMETRICW *measures, DWORD kind, LPARAM given) {
    (void)measures, (void)kind;
    char name[LF_FACESIZE * 4];
    if (font->lfFaceName[0] == L'@') return 1;
    int bytes = WideCharToMultiByte(CP_UTF8, 0, font->lfFaceName, -1, name, sizeof name, NULL, NULL);
    if (bytes <= 1) return 1;
    Listing *listing = (Listing *)given;
    write_down(listing, name, (uint64_t)bytes - 1);
    const char *pitch = (font->lfPitchAndFamily & FIXED_PITCH) != 0 ? "\t100\n" : "\t0\n";
    write_down(listing, pitch, strlen(pitch));
    return 1;
}

uint64_t vlad_windows_copy_font_families(uint8_t *into, uint64_t room) {
    Listing listing = { .into = into, .room = room };
    LOGFONTW every = { .lfCharSet = DEFAULT_CHARSET };
    HDC screen = GetDC(NULL);
    if (!screen) return 0;
    EnumFontFamiliesExW(screen, &every, list_family, (LPARAM)&listing, 0);
    ReleaseDC(NULL, screen);
    return listing.length;
}
