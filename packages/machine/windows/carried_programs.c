#include <winsock2.h>
#include <windows.h>
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "command_line.h"
#include "own_copy.h"

enum { PIECE_BYTES = 1 << 16, LONGEST_PROGRAM = 32768, ENDED_BY_US = 1, LAST_COMPLAINT_MS = 500 };

typedef struct Carried {
    HANDLE job;
    HANDLE process;
    HANDLE hears;
    HANDLE says;
    HANDLE complains;
    HANDLE has_complained;
    SOCKET line;
    SOCKET complaints;
    LONG holders;
} Carried;

static void let_go(Carried *carried) {
    if (InterlockedDecrement(&carried->holders) > 0) return;
    HANDLE held[] = {carried->job, carried->process, carried->hears, carried->says, carried->complains, carried->has_complained};
    for (size_t at = 0; at < sizeof held / sizeof *held; at++) {
        if (held[at]) CloseHandle(held[at]);
    }
    if (carried->line != INVALID_SOCKET) closesocket(carried->line);
    if (carried->complaints != INVALID_SOCKET) closesocket(carried->complaints);
    free(carried);
}

static void carry(HANDLE from, SOCKET to) {
    char *piece = malloc(PIECE_BYTES);
    DWORD count = 0;
    bool is_heard = true;
    while (piece && ReadFile(from, piece, PIECE_BYTES, &count, NULL)) {
        for (DWORD sent = 0; is_heard && sent < count;) {
            int taken = send(to, piece + sent, (int)(count - sent), 0);
            is_heard = taken > 0;
            if (is_heard) sent += (DWORD)taken;
        }
    }
    free(piece);
}

static DWORD WINAPI carry_complaints(void *given) {
    Carried *carried = given;
    carry(carried->complains, carried->complaints);
    shutdown(carried->complaints, SD_SEND);
    SetEvent(carried->has_complained);
    let_go(carried);
    return 0;
}

static DWORD WINAPI carry_words(void *given) {
    Carried *carried = given;
    carry(carried->says, carried->line);
    WaitForSingleObject(carried->has_complained, LAST_COMPLAINT_MS);
    shutdown(carried->line, SD_SEND);
    let_go(carried);
    return 0;
}

static DWORD WINAPI carry_what_is_told(void *given) {
    Carried *carried = given;
    char *piece = malloc(PIECE_BYTES);
    int count = 0;
    bool is_heard = true;
    while (piece && (count = recv(carried->line, piece, PIECE_BYTES, 0)) > 0) {
        for (DWORD from = 0, written = 0; is_heard && from < (DWORD)count; from += written) {
            is_heard = WriteFile(carried->hears, piece + from, (DWORD)count - from, &written, NULL);
        }
    }
    free(piece);
    TerminateJobObject(carried->job, ENDED_BY_US);
    let_go(carried);
    return 0;
}

static bool begin(LPTHREAD_START_ROUTINE work, Carried *carried) {
    InterlockedIncrement(&carried->holders);
    HANDLE thread = CreateThread(NULL, 0, work, carried, 0, NULL);
    if (thread) return CloseHandle(thread);
    let_go(carried);
    return false;
}

static wchar_t *found_on_path(const wchar_t *name) {
    DWORD room = name ? GetEnvironmentVariableW(L"PATH", NULL, 0) : 0;
    wchar_t *path = calloc((size_t)room + 1, sizeof *path);
    wchar_t *found = calloc(LONGEST_PROGRAM, sizeof *found);
    bool is_found = path && found && room > 0 && GetEnvironmentVariableW(L"PATH", path, room) > 0 && SearchPathW(path, name, L".exe", LONGEST_PROGRAM, found, NULL) > 0;
    free(path);
    if (is_found) return found;
    free(found);
    SetLastError(ERROR_FILE_NOT_FOUND);
    return NULL;
}

static bool open_pipe(HANDLE *reads, HANDLE *writes, HANDLE *theirs) {
    return CreatePipe(reads, writes, NULL, PIECE_BYTES) && SetHandleInformation(*theirs, HANDLE_FLAG_INHERIT, HANDLE_FLAG_INHERIT);
}

static LPPROC_THREAD_ATTRIBUTE_LIST only_these(HANDLE *inherited, size_t bytes) {
    SIZE_T room = 0;
    InitializeProcThreadAttributeList(NULL, 1, 0, &room);
    LPPROC_THREAD_ATTRIBUTE_LIST attributes = calloc(1, room);
    if (attributes && InitializeProcThreadAttributeList(attributes, 1, 0, &room)
        && UpdateProcThreadAttribute(attributes, 0, PROC_THREAD_ATTRIBUTE_HANDLE_LIST, inherited, bytes, NULL, NULL)) return attributes;
    free(attributes);
    return NULL;
}

static bool start(Carried *carried, const wchar_t *program, wchar_t *line, HANDLE *theirs, size_t bytes, int32_t *number) {
    JOBOBJECT_EXTENDED_LIMIT_INFORMATION limits = {.BasicLimitInformation.LimitFlags = JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE};
    STARTUPINFOEXW how = {.StartupInfo = {.cb = sizeof how, .dwFlags = STARTF_USESTDHANDLES, .hStdInput = theirs[0], .hStdOutput = theirs[1], .hStdError = theirs[2]}};
    PROCESS_INFORMATION started = {0};
    how.lpAttributeList = only_these(theirs, bytes);
    if (!how.lpAttributeList || !SetInformationJobObject(carried->job, JobObjectExtendedLimitInformation, &limits, sizeof limits)) return false;
    DWORD manner = EXTENDED_STARTUPINFO_PRESENT | CREATE_NO_WINDOW | CREATE_SUSPENDED;
    bool is_started = CreateProcessW(program, line, NULL, NULL, TRUE, manner, NULL, NULL, &how.StartupInfo, &started);
    DWORD reason = GetLastError();
    DeleteProcThreadAttributeList(how.lpAttributeList);
    free(how.lpAttributeList);
    SetLastError(reason);
    if (!is_started) return false;
    carried->process = started.hProcess;
    AssignProcessToJobObject(carried->job, started.hProcess);
    ResumeThread(started.hThread);
    CloseHandle(started.hThread);
    *number = (int32_t)started.dwProcessId;
    return true;
}

static void speak_plainly(SOCKET socket) {
    u_long waits = 0;
    BOOL is_eager = TRUE;
    ioctlsocket(socket, FIONBIO, &waits);
    setsockopt(socket, IPPROTO_TCP, TCP_NODELAY, (const char *)&is_eager, sizeof is_eager);
}

static int32_t refused(DWORD reason) {
    switch (reason) {
    case ERROR_FILE_NOT_FOUND:
    case ERROR_PATH_NOT_FOUND: errno = ENOENT; break;
    case ERROR_BAD_EXE_FORMAT: errno = ENOEXEC; break;
    case ERROR_NOT_ENOUGH_MEMORY: errno = ENOMEM; break;
    default: errno = EACCES;
    }
    return -1;
}

int32_t vlad_machine_carry_program(const uint8_t *words, uint64_t bytes, uint64_t line, uint64_t complaints) {
    Carried *carried = calloc(1, sizeof *carried);
    if (!carried) return refused(ERROR_NOT_ENOUGH_MEMORY);
    HANDLE theirs[3] = {0};
    int32_t number = -1;
    carried->holders = 1;
    carried->line = own_copy((SOCKET)line);
    carried->complaints = own_copy((SOCKET)complaints);
    carried->job = CreateJobObjectW(NULL, NULL);
    carried->has_complained = CreateEventW(NULL, TRUE, FALSE, NULL);
    wchar_t *name = vlad_machine_wide((const char *)words, strnlen((const char *)words, (size_t)bytes));
    wchar_t *command = vlad_machine_line_of(words, bytes);
    wchar_t *program = found_on_path(name);
    bool is_ready = program && command && carried->job && carried->has_complained && carried->line != INVALID_SOCKET && carried->complaints != INVALID_SOCKET
        && open_pipe(&theirs[0], &carried->hears, &theirs[0]) && open_pipe(&carried->says, &theirs[1], &theirs[1]) && open_pipe(&carried->complains, &theirs[2], &theirs[2]);
    bool is_started = is_ready && start(carried, program, command, theirs, sizeof theirs, &number);
    DWORD reason = GetLastError();
    for (size_t at = 0; at < 3; at++) {
        if (theirs[at]) CloseHandle(theirs[at]);
    }
    free(name);
    free(program);
    free(command);
    if (is_started) {
        speak_plainly(carried->line);
        speak_plainly(carried->complaints);
        begin(carry_complaints, carried);
        begin(carry_words, carried);
        begin(carry_what_is_told, carried);
    }
    let_go(carried);
    return is_started ? number : refused(reason);
}
