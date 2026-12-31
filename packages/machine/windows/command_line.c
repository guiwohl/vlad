#include <winsock2.h>
#include <windows.h>
#include <errno.h>
#include <stdlib.h>
#include <string.h>

#include "beginnings.h"
#include "command_line.h"
#include "own_program.h"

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

static bool push_word(wchar_t *line, const wchar_t *word, bool is_plain) {
    size_t length = wcslen(line);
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

bool vlad_machine_push_word(wchar_t *line, const wchar_t *word) { return push_word(line, word, *word && !wcspbrk(word, L" \t\n\v\"")); }

bool vlad_machine_push_quoted(wchar_t *line, const wchar_t *word) { return push_word(line, word, false); }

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

static const wchar_t FORMER[] = L"VLAD_COMES_AFTER";

enum { FORMER_AWAITED_FOR_MS = 10000, LONGEST_NUMBER = 16 };

static void tell_the_next_one(void) {
    wchar_t number[LONGEST_NUMBER];
    _ultow_s(GetCurrentProcessId(), number, LONGEST_NUMBER, 10);
    SetEnvironmentVariableW(FORMER, number);
}

int32_t vlad_machine_let_former_end(void) {
    vlad_machine_remember_own_program();
    wchar_t number[LONGEST_NUMBER];
    DWORD length = GetEnvironmentVariableW(FORMER, number, LONGEST_NUMBER);
    SetEnvironmentVariableW(FORMER, NULL);
    HANDLE former = length > 0 && length < LONGEST_NUMBER ? OpenProcess(SYNCHRONIZE, FALSE, wcstoul(number, NULL, 10)) : NULL;
    if (!former) return 0;
    WaitForSingleObject(former, FORMER_AWAITED_FOR_MS);
    CloseHandle(former);
    return 0;
}

int32_t vlad_machine_start_next(const uint8_t *words, uint64_t bytes, int64_t *began_ns) {
    wchar_t *line = vlad_machine_line_of(words, bytes);
    STARTUPINFOW how = {.cb = sizeof how};
    PROCESS_INFORMATION started = {0};
    tell_the_next_one();
    bool is_started = line && CreateProcessW(NULL, line, NULL, NULL, FALSE, DETACHED_PROCESS | CREATE_NEW_PROCESS_GROUP, NULL, NULL, &how, &started);
    free(line);
    if (is_started) {
        *began_ns = vlad_machine_beginning_of(started.hProcess);
        CloseHandle(started.hThread);
        CloseHandle(started.hProcess);
        return (int32_t)started.dwProcessId;
    }
    DWORD reason = GetLastError();
    SetEnvironmentVariableW(FORMER, NULL);
    errno = reason == ERROR_FILE_NOT_FOUND ? ENOENT : EACCES;
    return -1;
}

int32_t vlad_machine_leave_to_the_next(void) { ExitProcess(0); }
