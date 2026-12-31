#include <winsock2.h>
#include <windows.h>
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

enum {
    HANGUP,
    INTERRUPT,
    QUIT,
    TERMINATE,
    KILL,
    EXITED = 1,
    KILLED = 2,
    NUMBER_OF_HANGUP = 1,
    NUMBER_OF_KILL = 9,
    NUMBER_OF_TERMINATE = 15,
    LONGEST_LINE = 32767,
    LONGEST_PATH = 32768,
    PIECE_BYTES = 1 << 16,
};

typedef struct Terminal {
    struct Terminal *next;
    HPCON console;
    HANDLE job;
    HANDLE process;
    HANDLE keyboard;
    HANDLE screen;
    HANDLE drained;
    SOCKET line;
    DWORD number;
    LONG is_closing;
    LONG holders;
    uint32_t ended_by;
} Terminal;

static SRWLOCK guard = SRWLOCK_INIT;
static Terminal *terminals = NULL;

wchar_t *vlad_machine_wide(const char *text, size_t bytes);

bool vlad_machine_push_word(wchar_t *line, const wchar_t *word);

static int32_t error_of(DWORD reason) {
    switch (reason) {
    case ERROR_FILE_NOT_FOUND:
    case ERROR_PATH_NOT_FOUND:
    case ERROR_DIRECTORY: return ENOENT;
    case ERROR_ACCESS_DENIED: return EACCES;
    case ERROR_NOT_ENOUGH_MEMORY: return ENOMEM;
    case ERROR_BAD_EXE_FORMAT: return ENOEXEC;
    default: return EINVAL;
    }
}

static void let_go(Terminal *terminal) {
    if (InterlockedDecrement(&terminal->holders) > 0) return;
    if (terminal->keyboard) CloseHandle(terminal->keyboard);
    if (terminal->screen) CloseHandle(terminal->screen);
    if (terminal->process) CloseHandle(terminal->process);
    if (terminal->job) CloseHandle(terminal->job);
    if (terminal->drained) CloseHandle(terminal->drained);
    if (terminal->line != INVALID_SOCKET) closesocket(terminal->line);
    free(terminal);
}

static bool send_whole(SOCKET line, const char *bytes, DWORD count) {
    DWORD sent = 0;
    while (sent < count) {
        int taken = send(line, bytes + sent, (int)(count - sent), 0);
        if (taken <= 0) return false;
        sent += (DWORD)taken;
    }
    return true;
}

static DWORD WINAPI carry_the_screen(void *given) {
    Terminal *terminal = given;
    char *piece = malloc(PIECE_BYTES);
    DWORD count = 0;
    bool is_heard = true;
    while (piece && ReadFile(terminal->screen, piece, PIECE_BYTES, &count, NULL)) {
        if (count > 0 && is_heard) is_heard = send_whole(terminal->line, piece, count);
    }
    free(piece);
    WaitForSingleObject(terminal->process, INFINITE);
    SetEvent(terminal->drained);
    shutdown(terminal->line, SD_SEND);
    let_go(terminal);
    return 0;
}

static DWORD WINAPI carry_the_keyboard(void *given) {
    Terminal *terminal = given;
    char piece[4096];
    for (;;) {
        int count = recv(terminal->line, piece, sizeof piece, 0);
        DWORD written = 0;
        if (count <= 0) break;
        for (DWORD from = 0; from < (DWORD)count; from += written) {
            if (!WriteFile(terminal->keyboard, piece + from, (DWORD)count - from, &written, NULL)) break;
        }
    }
    let_go(terminal);
    return 0;
}

static DWORD WINAPI close_console(void *given) {
    Terminal *terminal = given;
    if (InterlockedExchange(&terminal->is_closing, 1) == 0) {
        AcquireSRWLockExclusive(&guard);
        HPCON console = terminal->console;
        terminal->console = NULL;
        ReleaseSRWLockExclusive(&guard);
        ClosePseudoConsole(console);
    }
    let_go(terminal);
    return 0;
}

static DWORD WINAPI wait_for_the_end(void *given) {
    Terminal *terminal = given;
    WaitForSingleObject(terminal->process, INFINITE);
    return close_console(terminal);
}

static bool begin(LPTHREAD_START_ROUTINE work, Terminal *terminal) {
    InterlockedIncrement(&terminal->holders);
    HANDLE thread = CreateThread(NULL, 0, work, terminal, 0, NULL);
    if (thread) return CloseHandle(thread);
    let_go(terminal);
    return false;
}

static wchar_t *full_place(const uint8_t *place, uint64_t bytes) {
    wchar_t *given = vlad_machine_wide((const char *)place, bytes > 0 ? (size_t)bytes - 1 : 0);
    wchar_t *full = calloc(LONGEST_PATH, sizeof *full);
    bool is_told = given && full && *given && GetFullPathNameW(given, LONGEST_PATH - 1, full, NULL) > 0;
    free(given);
    if (is_told) return full;
    free(full);
    return NULL;
}

static const wchar_t *value_in(const wchar_t *environment, const wchar_t *name) {
    size_t length = wcslen(name);
    for (const wchar_t *entry = environment; entry && *entry; entry += wcslen(entry) + 1) {
        if (_wcsnicmp(entry, name, length) == 0 && entry[length] == L'=') return entry + length + 1;
    }
    return NULL;
}

static bool find_program(const wchar_t *name, const wchar_t *folder, const wchar_t *path, wchar_t *into) {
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

static bool is_script(const wchar_t *program) {
    const wchar_t *ending = wcsrchr(program, L'.');
    return ending && (_wcsicmp(ending, L".cmd") == 0 || _wcsicmp(ending, L".bat") == 0);
}

static bool push_words(wchar_t *line, const uint8_t *words, uint64_t bytes, bool are_for_script) {
    uint64_t from = strnlen((const char *)words, (size_t)bytes) + 1;
    while (from < bytes) {
        size_t length = strnlen((const char *)words + from, (size_t)(bytes - from));
        wchar_t *word = vlad_machine_wide((const char *)words + from, length);
        bool is_pushed = word && !(are_for_script && wcspbrk(word, L"\"%\r\n")) && vlad_machine_push_word(line, word);
        free(word);
        if (!is_pushed) return false;
        from += length + 1;
    }
    return true;
}

static wchar_t *line_for(const wchar_t *program, const uint8_t *words, uint64_t bytes) {
    wchar_t *line = calloc(LONGEST_LINE + 1, sizeof *line);
    if (!line) return NULL;
    bool are_for_script = is_script(program);
    wchar_t *inner = calloc(LONGEST_LINE + 1, sizeof *inner);
    bool fits = inner && vlad_machine_push_word(inner, program) && push_words(inner, words, bytes, are_for_script)
        && wcslen(line) + wcslen(inner) + 16 < LONGEST_LINE;
    if (fits && are_for_script) {
        wcscpy(line, L"cmd.exe /d /s /c \"");
        wcscat(line, inner);
        wcscat(line, L"\"");
    } else if (fits) wcscpy(line, inner);
    free(inner);
    if (fits) return line;
    free(line);
    return NULL;
}

static LPPROC_THREAD_ATTRIBUTE_LIST attributes_for(HPCON console) {
    SIZE_T bytes = 0;
    InitializeProcThreadAttributeList(NULL, 1, 0, &bytes);
    LPPROC_THREAD_ATTRIBUTE_LIST attributes = calloc(1, bytes);
    if (attributes && InitializeProcThreadAttributeList(attributes, 1, 0, &bytes)
        && UpdateProcThreadAttribute(attributes, 0, PROC_THREAD_ATTRIBUTE_PSEUDOCONSOLE, console, sizeof console, NULL, NULL)) return attributes;
    free(attributes);
    return NULL;
}

static DWORD open_console(Terminal *terminal, uint32_t cells) {
    HANDLE keyboard_end = NULL;
    HANDLE screen_end = NULL;
    COORD size = {.X = (SHORT)(cells & 0xFFFF), .Y = (SHORT)(cells >> 16)};
    if (size.X < 1) size.X = 1;
    if (size.Y < 1) size.Y = 1;
    if (!CreatePipe(&keyboard_end, &terminal->keyboard, NULL, 0)) return GetLastError();
    if (!CreatePipe(&terminal->screen, &screen_end, NULL, 0)) {
        CloseHandle(keyboard_end);
        return GetLastError();
    }
    HRESULT opened = CreatePseudoConsole(size, keyboard_end, screen_end, 0, &terminal->console);
    CloseHandle(keyboard_end);
    CloseHandle(screen_end);
    return SUCCEEDED(opened) ? ERROR_SUCCESS : ERROR_NOT_ENOUGH_MEMORY;
}

static void let_children_hear_control_c(void) { SetConsoleCtrlHandler(NULL, FALSE); }

static DWORD start_in_console(Terminal *terminal, const wchar_t *program, wchar_t *line, const wchar_t *folder, wchar_t *environment) {
    wchar_t interpreter[MAX_PATH] = {0};
    STARTUPINFOEXW how = {.StartupInfo = {.cb = sizeof how, .dwFlags = STARTF_USESTDHANDLES}};
    PROCESS_INFORMATION started = {0};
    how.lpAttributeList = attributes_for(terminal->console);
    if (!how.lpAttributeList) return ERROR_NOT_ENOUGH_MEMORY;
    if (is_script(program)) {
        GetSystemDirectoryW(interpreter, MAX_PATH - 16);
        wcscat(interpreter, L"\\cmd.exe");
        program = interpreter;
    }
    DWORD manner = EXTENDED_STARTUPINFO_PRESENT | CREATE_UNICODE_ENVIRONMENT | CREATE_SUSPENDED;
    let_children_hear_control_c();
    bool is_started = CreateProcessW(program, line, NULL, NULL, FALSE, manner, environment, folder, &how.StartupInfo, &started);
    DWORD reason = is_started ? ERROR_SUCCESS : GetLastError();
    DeleteProcThreadAttributeList(how.lpAttributeList);
    free(how.lpAttributeList);
    if (!is_started) return reason;
    terminal->process = started.hProcess;
    terminal->number = started.dwProcessId;
    AssignProcessToJobObject(terminal->job, started.hProcess);
    ResumeThread(started.hThread);
    CloseHandle(started.hThread);
    return ERROR_SUCCESS;
}

static void enlist(Terminal *terminal) {
    AcquireSRWLockExclusive(&guard);
    terminal->next = terminals;
    terminals = terminal;
    ReleaseSRWLockExclusive(&guard);
}

static void abandon(Terminal *terminal) {
    if (terminal->console) ClosePseudoConsole(terminal->console);
    let_go(terminal);
}

int32_t vlad_holder_spawn(const uint8_t *words, uint64_t words_bytes, const uint8_t *folder, uint64_t folder_bytes, const uint8_t *environment,
                          uint64_t environment_bytes, uint32_t cells, uint64_t line, int32_t *process) {
    Terminal *terminal = calloc(1, sizeof *terminal);
    if (!terminal) {
        closesocket((SOCKET)line);
        return ENOMEM;
    }
    terminal->line = (SOCKET)line;
    terminal->holders = 1;
    terminal->job = CreateJobObjectW(NULL, NULL);
    terminal->drained = CreateEventW(NULL, TRUE, FALSE, NULL);
    wchar_t *place = full_place(folder, folder_bytes);
    wchar_t *surroundings = vlad_machine_wide((const char *)environment, (size_t)environment_bytes);
    wchar_t *name = vlad_machine_wide((const char *)words, strnlen((const char *)words, (size_t)words_bytes));
    wchar_t *program = calloc(LONGEST_PATH, sizeof *program);
    DWORD reason = ERROR_NOT_ENOUGH_MEMORY;
    if (terminal->job && terminal->drained && surroundings && name && program) {
        reason = find_program(name, place, value_in(surroundings, L"PATH"), program) ? ERROR_SUCCESS : ERROR_FILE_NOT_FOUND;
        wchar_t *said = reason == ERROR_SUCCESS ? line_for(program, words, words_bytes) : NULL;
        if (reason == ERROR_SUCCESS && !said) reason = ERROR_INVALID_PARAMETER;
        if (reason == ERROR_SUCCESS) reason = open_console(terminal, cells);
        if (reason == ERROR_SUCCESS) reason = start_in_console(terminal, program, said, place, surroundings);
        free(said);
    }
    free(place);
    free(surroundings);
    free(name);
    free(program);
    if (reason != ERROR_SUCCESS) {
        abandon(terminal);
        return error_of(reason);
    }
    *process = (int32_t)terminal->number;
    enlist(terminal);
    begin(carry_the_screen, terminal);
    begin(carry_the_keyboard, terminal);
    begin(wait_for_the_end, terminal);
    return 0;
}

static Terminal *held(int32_t process) {
    AcquireSRWLockShared(&guard);
    Terminal *terminal = terminals;
    while (terminal && terminal->number != (DWORD)process) terminal = terminal->next;
    if (terminal) InterlockedIncrement(&terminal->holders);
    ReleaseSRWLockShared(&guard);
    return terminal;
}

static void delist(Terminal *terminal) {
    AcquireSRWLockExclusive(&guard);
    Terminal **link = &terminals;
    while (*link && *link != terminal) link = &(*link)->next;
    bool was_listed = *link != NULL;
    if (was_listed) *link = terminal->next;
    ReleaseSRWLockExclusive(&guard);
    if (was_listed) let_go(terminal);
}

int32_t vlad_holder_resize(int32_t process, uint32_t cells) {
    Terminal *terminal = held(process);
    if (!terminal) return ESRCH;
    COORD size = {.X = (SHORT)(cells & 0xFFFF), .Y = (SHORT)(cells >> 16)};
    AcquireSRWLockShared(&guard);
    bool is_resized = size.X > 0 && size.Y > 0 && terminal->console && SUCCEEDED(ResizePseudoConsole(terminal->console, size));
    ReleaseSRWLockShared(&guard);
    let_go(terminal);
    return is_resized ? 0 : EINVAL;
}

static void close_with(Terminal *terminal, uint32_t number) {
    if (terminal->ended_by == 0) terminal->ended_by = number;
    begin(close_console, terminal);
}

int32_t vlad_holder_signal(int32_t process, int32_t signal) {
    static const char STOP = 0x03;
    Terminal *terminal = held(process);
    DWORD written = 0;
    if (!terminal) return ESRCH;
    switch (signal) {
    case HANGUP: close_with(terminal, NUMBER_OF_HANGUP); break;
    case INTERRUPT: WriteFile(terminal->keyboard, &STOP, 1, &written, NULL); break;
    case KILL:
        terminal->ended_by = NUMBER_OF_KILL;
        TerminateJobObject(terminal->job, NUMBER_OF_KILL);
        break;
    default: close_with(terminal, NUMBER_OF_TERMINATE); break;
    }
    let_go(terminal);
    return 0;
}

int32_t vlad_holder_look_for_end(int32_t process, int32_t *kind, uint32_t *value) {
    Terminal *terminal = held(process);
    if (!terminal) {
        *kind = 0;
        return 1;
    }
    bool has_ended = WaitForSingleObject(terminal->drained, 0) == WAIT_OBJECT_0;
    if (has_ended) {
        DWORD code = 0;
        GetExitCodeProcess(terminal->process, &code);
        *kind = terminal->ended_by ? KILLED : EXITED;
        *value = terminal->ended_by ? terminal->ended_by : code;
        delist(terminal);
    }
    let_go(terminal);
    return has_ended ? 1 : 0;
}

int32_t vlad_holder_end(int32_t process, int32_t patience_ms) {
    Terminal *terminal = held(process);
    if (!terminal) return 0;
    close_with(terminal, NUMBER_OF_HANGUP);
    if (WaitForSingleObject(terminal->process, (DWORD)patience_ms) != WAIT_OBJECT_0) TerminateJobObject(terminal->job, NUMBER_OF_KILL);
    delist(terminal);
    let_go(terminal);
    return 0;
}

int32_t vlad_holder_speak_to(const char *path) {
    wchar_t *place = vlad_machine_wide(path, strlen(path));
    HANDLE log = place ? CreateFileW(place, FILE_APPEND_DATA, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL, CREATE_ALWAYS, 0, NULL) : INVALID_HANDLE_VALUE;
    free(place);
    if (log == INVALID_HANDLE_VALUE) return EACCES;
    SetStdHandle(STD_OUTPUT_HANDLE, log);
    SetStdHandle(STD_ERROR_HANDLE, log);
    return 0;
}
