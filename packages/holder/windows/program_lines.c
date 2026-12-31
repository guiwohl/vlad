#include "program_lines.h"
#include <stdlib.h>
#include <string.h>

bool vlad_machine_push_word(wchar_t *line, const wchar_t *word);

bool vlad_machine_push_quoted(wchar_t *line, const wchar_t *word);

enum { ROOM_FOR_THE_INTERPRETER = 40 };

static const wchar_t READ_BY_THE_INTERPRETER_EVEN_IN_QUOTES[] = L"\"%\r\n";

static bool push_for_script(wchar_t *line, const wchar_t *word) {
    return !wcspbrk(word, READ_BY_THE_INTERPRETER_EVEN_IN_QUOTES) && vlad_machine_push_quoted(line, word);
}

wchar_t *vlad_holder_full_place(const uint8_t *place, uint64_t bytes) {
    wchar_t *given = vlad_machine_wide((const char *)place, bytes > 0 ? (size_t)bytes - 1 : 0);
    wchar_t *full = calloc(LONGEST_PATH, sizeof *full);
    bool is_told = given && full && *given && GetFullPathNameW(given, LONGEST_PATH - 1, full, NULL) > 0;
    free(given);
    if (is_told) return full;
    free(full);
    return NULL;
}

const wchar_t *vlad_holder_value_in(const wchar_t *environment, const wchar_t *name) {
    size_t length = wcslen(name);
    for (const wchar_t *entry = environment; entry && *entry; entry += wcslen(entry) + 1) {
        if (_wcsnicmp(entry, name, length) == 0 && entry[length] == L'=') return entry + length + 1;
    }
    return NULL;
}

bool vlad_holder_find_program(const wchar_t *name, const wchar_t *folder, const wchar_t *path, wchar_t *into) {
    static const wchar_t *const ENDINGS[] = {L".exe", L".com", L".cmd", L".bat"};
    bool has_place = wcspbrk(name, L"/\\:") != NULL;
    const wchar_t *looked_in = has_place ? folder : path;
    for (size_t at = 0; at < sizeof ENDINGS / sizeof *ENDINGS; at++) {
        if (SearchPathW(looked_in, name, ENDINGS[at], LONGEST_PATH, into, NULL) > 0) {
            const wchar_t *ending = wcsrchr(into, L'.');
            for (size_t known = 0; ending && known < sizeof ENDINGS / sizeof *ENDINGS; known++) {
                if (_wcsicmp(ending, ENDINGS[known]) == 0) return true;
            }
        }
    }
    return false;
}

bool vlad_holder_is_script(const wchar_t *program) {
    const wchar_t *ending = wcsrchr(program, L'.');
    return ending && (_wcsicmp(ending, L".cmd") == 0 || _wcsicmp(ending, L".bat") == 0);
}

static bool push_words(wchar_t *line, const uint8_t *words, uint64_t bytes, bool are_for_script) {
    uint64_t from = strnlen((const char *)words, (size_t)bytes) + 1;
    while (from < bytes) {
        size_t length = strnlen((const char *)words + from, (size_t)(bytes - from));
        wchar_t *word = vlad_machine_wide((const char *)words + from, length);
        bool is_pushed = word && (are_for_script ? push_for_script(line, word) : vlad_machine_push_word(line, word));
        free(word);
        if (!is_pushed) return false;
        from += length + 1;
    }
    return true;
}

wchar_t *vlad_holder_line_for(const wchar_t *program, const uint8_t *words, uint64_t bytes) {
    wchar_t *line = calloc(LONGEST_LINE + 1, sizeof *line);
    if (!line) return NULL;
    bool are_for_script = vlad_holder_is_script(program);
    wchar_t *inner = calloc(LONGEST_LINE + 1, sizeof *inner);
    bool fits = inner && (are_for_script ? push_for_script(inner, program) : vlad_machine_push_word(inner, program)) && push_words(inner, words, bytes, are_for_script)
        && wcslen(line) + wcslen(inner) + ROOM_FOR_THE_INTERPRETER < LONGEST_LINE;
    if (fits && are_for_script) {
        wcscpy(line, L"cmd.exe /e:on /v:off /d /s /c \"");
        wcscat(line, inner);
        wcscat(line, L"\"");
    } else if (fits) wcscpy(line, inner);
    free(inner);
    if (fits) return line;
    free(line);
    return NULL;
}
