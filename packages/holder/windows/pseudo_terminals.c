#include <winsock2.h>
#include <windows.h>
#include "program_lines.h"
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
    PIECE_BYTES = 1 << 16,
    KEYBOARD_BYTES = 4096,
    LONGEST_KEY = 32,
    REST_OF_KEY_WITHIN_US = 10000,
};

typedef struct Terminal {
    struct Terminal *next;
    HPCON console;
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

static const char ESCAPE = 0x1b;

static SRWLOCK guard = SRWLOCK_INIT;
static Terminal *terminals = NULL;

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

static void write_keys(HANDLE keyboard, const char *keys, int count) {
    DWORD written = 0;
    if (count > 0) FlushFileBuffers(keyboard);
    for (DWORD from = 0; from < (DWORD)count; from += written) {
        if (!WriteFile(keyboard, keys + from, (DWORD)count - from, &written, NULL)) break;
    }
}

static bool is_whole_key(const char *key, int count) {
    if (count < 2) return false;
    if (key[1] == 'O') return count > 2;
    if (key[1] != '[') return true;
    for (int at = 2; at < count; at++) {
        if (key[at] >= '@' && key[at] <= '~') return true;
    }
    return false;
}

static int whole_keys(const char *keys, int count) {
    int start = count - 1;
    while (start >= 0 && start >= count - LONGEST_KEY && keys[start] != ESCAPE) start--;
    if (start < 0 || keys[start] != ESCAPE || is_whole_key(keys + start, count - start)) return count;
    return start > 0 && keys[start - 1] == ESCAPE ? start - 1 : start;
}

static bool hears_more_soon(SOCKET line) {
    fd_set lines = {.fd_count = 1, .fd_array = {line}};
    struct timeval patience = {.tv_usec = REST_OF_KEY_WITHIN_US};
    return select(0, &lines, NULL, NULL, &patience) != 0;
}

static DWORD WINAPI carry_the_keyboard(void *given) {
    Terminal *terminal = given;
    char keys[KEYBOARD_BYTES];
    int held = 0;
    for (;;) {
        if (held > 0 && !hears_more_soon(terminal->line)) {
            write_keys(terminal->keyboard, keys, held);
            held = 0;
        }
        int count = recv(terminal->line, keys + held, KEYBOARD_BYTES - held, 0);
        if (count <= 0) break;
        held += count;
        int whole = held == 1 ? held : whole_keys(keys, held);
        write_keys(terminal->keyboard, keys, whole);
        held -= whole;
        memmove(keys, keys + whole, (size_t)held);
    }
    write_keys(terminal->keyboard, keys, held);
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

static DWORD ready_in_console(Terminal *terminal, const wchar_t *program, wchar_t *line, const wchar_t *folder, wchar_t *environment, HANDLE *resting) {
    wchar_t interpreter[MAX_PATH] = {0};
    STARTUPINFOEXW how = {.StartupInfo = {.cb = sizeof how, .dwFlags = STARTF_USESTDHANDLES}};
    PROCESS_INFORMATION started = {0};
    how.lpAttributeList = attributes_for(terminal->console);
    if (!how.lpAttributeList) return ERROR_NOT_ENOUGH_MEMORY;
    if (vlad_holder_is_script(program)) {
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
    *resting = started.hThread;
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

static void let_the_console_close_unheard(Terminal *terminal) {
    CloseHandle(terminal->screen);
    terminal->screen = NULL;
}

static bool carry_both_ways(Terminal *terminal) {
    if (!begin(carry_the_screen, terminal)) {
        let_the_console_close_unheard(terminal);
        return false;
    }
    return begin(carry_the_keyboard, terminal) && begin(wait_for_the_end, terminal);
}

static void end_what_never_ran(Terminal *terminal) {
    TerminateProcess(terminal->process, NUMBER_OF_KILL);
    shutdown(terminal->line, SD_BOTH);
    close_console(terminal);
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
    terminal->drained = CreateEventW(NULL, TRUE, FALSE, NULL);
    wchar_t *place = vlad_holder_full_place(folder, folder_bytes);
    wchar_t *surroundings = vlad_machine_wide((const char *)environment, (size_t)environment_bytes);
    wchar_t *name = vlad_machine_wide((const char *)words, strnlen((const char *)words, (size_t)words_bytes));
    wchar_t *program = calloc(LONGEST_PATH, sizeof *program);
    HANDLE resting = NULL;
    DWORD reason = ERROR_NOT_ENOUGH_MEMORY;
    if (terminal->drained && surroundings && name && program) {
        reason = vlad_holder_find_program(name, place, vlad_holder_value_in(surroundings, L"PATH"), program) ? ERROR_SUCCESS : ERROR_FILE_NOT_FOUND;
        wchar_t *said = reason == ERROR_SUCCESS ? vlad_holder_line_for(program, words, words_bytes) : NULL;
        if (reason == ERROR_SUCCESS && !said) reason = ERROR_INVALID_PARAMETER;
        if (reason == ERROR_SUCCESS) reason = open_console(terminal, cells);
        if (reason == ERROR_SUCCESS) reason = ready_in_console(terminal, program, said, place, surroundings, &resting);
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
    bool is_carried = carry_both_ways(terminal);
    if (is_carried) {
        *process = (int32_t)terminal->number;
        enlist(terminal);
        ResumeThread(resting);
    } else end_what_never_ran(terminal);
    CloseHandle(resting);
    return is_carried ? 0 : ENOMEM;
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
        TerminateProcess(terminal->process, NUMBER_OF_KILL);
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
    if (WaitForSingleObject(terminal->process, (DWORD)patience_ms) != WAIT_OBJECT_0) TerminateProcess(terminal->process, NUMBER_OF_KILL);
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
