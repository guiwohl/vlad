#include <windows.h>
#include <shellapi.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "words.h"

enum { NOTHING_COPIED = 0, CLIPBOARD_BUSY = 1, TIMES_TO_TRY = 5, PAUSE_MS = 10 };

uint32_t vlad_windows_open_address(const uint8_t *address, uint64_t length) {
    wchar_t *words = wide_words(address, length);
    INT_PTR answer = words ? (INT_PTR)ShellExecuteW(NULL, L"open", words, NULL, NULL, SW_SHOWNORMAL) : 0;
    free(words);
    return answer > 32;
}

static BOOL open_clipboard(void) {
    for (int attempt = 0; attempt < TIMES_TO_TRY; attempt++) {
        if (OpenClipboard(NULL)) return TRUE;
        Sleep(PAUSE_MS);
    }
    return FALSE;
}

uint64_t vlad_windows_copy_picture(uint8_t *into, uint64_t room) {
    if (!open_clipboard()) return CLIPBOARD_BUSY;
    HANDLE held = GetClipboardData(RegisterClipboardFormatW(L"PNG"));
    const void *bytes = held ? GlobalLock(held) : NULL;
    uint64_t length = bytes ? GlobalSize(held) : NOTHING_COPIED;
    if (bytes && length <= room) memcpy(into, bytes, length);
    if (bytes) GlobalUnlock(held);
    CloseClipboard();
    return length;
}
