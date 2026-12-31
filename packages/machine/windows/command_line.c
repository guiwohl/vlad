#include <winsock2.h>
#include <windows.h>
#include <errno.h>
#include <stdlib.h>
#include <string.h>

#include "command_line.h"

wchar_t *vlad_machine_wide(const char *text, size_t bytes) {
    if (bytes > INT32_MAX / 2) return NULL;
    wchar_t *wide = calloc(bytes + 1, sizeof *wide);
    if (wide && bytes > 0 && MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, text, (int)bytes, wide, (int)bytes) == 0) {
        free(wide);
        return NULL;
    }
    return wide;
}

static bool push(wchar_t *line, size_t *length, wchar_t letter, size_t times) {
    if (*length + times >= LONGEST_COMMAND_LINE) return false;
    for (size_t at = 0; at < times; at++) line[(*length)++] = letter;
    line[*length] = 0;
    return true;
}

bool vlad_machine_push_word(wchar_t *line, const wchar_t *word) {
    size_t length = wcslen(line);
    bool is_plain = *word && !wcspbrk(word, L" \t\n\v\"");
    bool fits = length == 0 || push(line, &length, L' ', 1);
    if (!is_plain) fits = fits && push(line, &length, L'"', 1);
    size_t slashes = 0;
    for (const wchar_t *letter = word; fits && *letter; letter++) {
        if (*letter == L'\\') {
            slashes++;
            continue;
        }
        size_t escaped = *letter == L'"' ? slashes * 2 + 1 : slashes;
        fits = push(line, &length, L'\\', escaped) && push(line, &length, *letter, 1);
        slashes = 0;
    }
    fits = fits && push(line, &length, L'\\', is_plain ? slashes : slashes * 2);
    return is_plain ? fits : fits && push(line, &length, L'"', 1);
}

wchar_t *vlad_machine_line_of(const uint8_t *words, uint64_t bytes) {
    wchar_t *line = calloc(LONGEST_COMMAND_LINE + 1, sizeof *line);
    uint64_t from = 0;
    while (line && from < bytes) {
        size_t length = strnlen((const char *)words + from, (size_t)(bytes - from));
        wchar_t *word = vlad_machine_wide((const char *)words + from, length);
        bool is_pushed = word && vlad_machine_push_word(line, word);
        free(word);
        if (!is_pushed) {
            free(line);
            return NULL;
        }
        from += length + 1;
    }
    return line;
}

int32_t vlad_machine_go_on_as(const uint8_t *words, uint64_t bytes) {
    wchar_t *line = vlad_machine_line_of(words, bytes);
    STARTUPINFOW how = {.cb = sizeof how};
    PROCESS_INFORMATION started = {0};
    bool is_started = line && CreateProcessW(NULL, line, NULL, NULL, FALSE, DETACHED_PROCESS | CREATE_NEW_PROCESS_GROUP, NULL, NULL, &how, &started);
    free(line);
    if (is_started) ExitProcess(0);
    errno = GetLastError() == ERROR_FILE_NOT_FOUND ? ENOENT : EACCES;
    return -1;
}
