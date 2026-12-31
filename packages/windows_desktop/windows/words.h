#pragma once

#include <windows.h>
#include <stdint.h>
#include <stdlib.h>

static inline wchar_t *wide_words(const uint8_t *text, uint64_t length) {
    int room = length == 0 || length > INT32_MAX ? 0 : MultiByteToWideChar(CP_UTF8, 0, (const char *)text, (int)length, NULL, 0);
    wchar_t *words = calloc((size_t)room + 1, sizeof *words);
    if (words && room > 0) MultiByteToWideChar(CP_UTF8, 0, (const char *)text, (int)length, words, room);
    return words;
}
