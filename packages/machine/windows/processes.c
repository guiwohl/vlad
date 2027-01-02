#include <winsock2.h>
#include <windows.h>
#include <errno.h>
#include <shellapi.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <tlhelp32.h>
#include <winternl.h>

#include "beginnings.h"

enum {
    COMMAND_LINE_OF_PROCESS = 60,
    PARAMETERS_IN_PEB = 0x20,
    FOLDER_IN_PARAMETERS = 0x38,
    ENVIRONMENT_IN_PARAMETERS = 0x80,
    ENVIRONMENT_BYTES_IN_PARAMETERS = 0x3F0,
    LONGEST_ENVIRONMENT_BYTES = 1 << 20,
    LONGEST_PATH = 32768,
    ENDED_BY_US = 1,
};

static const uint64_t FROM_1601_TO_1970 = 116444736000000000ULL;

typedef NTSTATUS(NTAPI *AskProcess)(HANDLE, ULONG, PVOID, ULONG, PULONG);

static AskProcess ask_process(void) {
    return (AskProcess)(void *)GetProcAddress(GetModuleHandleW(L"ntdll.dll"), "NtQueryInformationProcess");
}

static int refused(void) {
    DWORD reason = GetLastError();
    errno = reason == ERROR_ACCESS_DENIED ? EACCES : reason == ERROR_INVALID_PARAMETER ? ESRCH : EINVAL;
    return -1;
}

static int64_t tell(const wchar_t *text, int length, uint8_t *into, uint64_t room) {
    if (length == 0) return 0;
    int written = WideCharToMultiByte(CP_UTF8, 0, text, length, (char *)into, room > INT32_MAX ? INT32_MAX : (int)room, NULL, NULL);
    if (written > 0) return written;
    errno = ERANGE;
    return -1;
}

int64_t vlad_machine_current_folder(uint8_t *into, uint64_t room) {
    wchar_t *path = malloc(LONGEST_PATH * sizeof *path);
    DWORD length = path ? GetCurrentDirectoryW(LONGEST_PATH, path) : 0;
    int64_t told = length > 0 && length < LONGEST_PATH ? tell(path, (int)length, into, room) : refused();
    free(path);
    return told;
}

int32_t vlad_machine_enter_folder(const char *path) {
    wchar_t *place = calloc(LONGEST_PATH, sizeof *place);
    bool has_entered = place && MultiByteToWideChar(CP_UTF8, 0, path, -1, place, LONGEST_PATH) > 0 && SetCurrentDirectoryW(place);
    free(place);
    return has_entered ? 0 : refused();
}

static bool read_there(HANDLE process, uint64_t place, void *into, size_t bytes) {
    SIZE_T count = 0;
    return ReadProcessMemory(process, (const void *)(uintptr_t)place, into, bytes, &count) && count == bytes;
}

static uint64_t parameters_of(HANDLE process) {
    PROCESS_BASIC_INFORMATION facts = {0};
    AskProcess ask = ask_process();
    uint64_t parameters = 0;
    if (!ask || ask(process, ProcessBasicInformation, &facts, sizeof facts, NULL) < 0) return 0;
    if (!read_there(process, (uint64_t)(uintptr_t)facts.PebBaseAddress + PARAMETERS_IN_PEB, &parameters, sizeof parameters)) return 0;
    return parameters;
}

int64_t vlad_machine_program_path(int32_t number, uint8_t *into, uint64_t room) {
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, (DWORD)number);
    if (!process) return refused();
    wchar_t *path = malloc(LONGEST_PATH * sizeof *path);
    DWORD length = LONGEST_PATH;
    int64_t told = -1;
    if (!path) errno = ENOMEM;
    else if (!QueryFullProcessImageNameW(process, 0, path, &length)) refused();
    else told = tell(path, (int)length, into, room);
    free(path);
    CloseHandle(process);
    return told;
}

int64_t vlad_machine_words(int32_t number, uint8_t *into, uint64_t room) {
    AskProcess ask = ask_process();
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, (DWORD)number);
    if (!process || !ask) return refused();
    ULONG bytes = 0;
    ask(process, COMMAND_LINE_OF_PROCESS, NULL, 0, &bytes);
    UNICODE_STRING *line = calloc(1, (size_t)bytes + sizeof(UNICODE_STRING) + sizeof(wchar_t));
    bool is_told = line && bytes > 0 && ask(process, COMMAND_LINE_OF_PROCESS, line, bytes, &bytes) >= 0;
    CloseHandle(process);
    if (!is_told || line->Length == 0) {
        free(line);
        errno = ESRCH;
        return -1;
    }
    int count = 0;
    wchar_t **words = CommandLineToArgvW(line->Buffer, &count);
    int64_t held = 0;
    for (int at = 0; words && at < count; at++) {
        int64_t length = tell(words[at], (int)wcslen(words[at]), into + held, room - (uint64_t)held);
        if (length < 0 || (uint64_t)(held + length + 1) >= room) break;
        held += length;
        into[held++] = 0;
    }
    LocalFree(words);
    free(line);
    return held;
}

int64_t vlad_machine_folder(int32_t number, uint8_t *into, uint64_t room) {
    HANDLE process = OpenProcess(PROCESS_QUERY_INFORMATION | PROCESS_VM_READ, FALSE, (DWORD)number);
    if (!process) return refused();
    UNICODE_STRING folder = {0};
    uint64_t parameters = parameters_of(process);
    int64_t told = -1;
    errno = ESRCH;
    if (parameters && read_there(process, parameters + FOLDER_IN_PARAMETERS, &folder, sizeof folder)) {
        wchar_t *text = malloc((size_t)folder.Length + sizeof *text);
        if (text && read_there(process, (uint64_t)(uintptr_t)folder.Buffer, text, folder.Length)) told = tell(text, folder.Length / (int)sizeof *text, into, room);
        free(text);
    }
    CloseHandle(process);
    return told;
}

int64_t vlad_machine_environment(int32_t number, uint8_t *into, uint64_t room) {
    HANDLE process = OpenProcess(PROCESS_QUERY_INFORMATION | PROCESS_VM_READ, FALSE, (DWORD)number);
    if (!process) return refused();
    uint64_t parameters = parameters_of(process);
    uint64_t place = 0;
    uint64_t bytes = 0;
    int64_t told = -1;
    errno = ESRCH;
    if (parameters && read_there(process, parameters + ENVIRONMENT_IN_PARAMETERS, &place, sizeof place)
        && read_there(process, parameters + ENVIRONMENT_BYTES_IN_PARAMETERS, &bytes, sizeof bytes) && bytes > 0 && bytes <= LONGEST_ENVIRONMENT_BYTES) {
        wchar_t *text = malloc((size_t)bytes);
        if (text && read_there(process, place, text, (size_t)bytes)) told = tell(text, (int)(bytes / sizeof *text), into, room);
        free(text);
    }
    CloseHandle(process);
    return told;
}

int64_t vlad_machine_beginning_of(HANDLE process) {
    FILETIME began, ended, kernel, user;
    if (!GetProcessTimes(process, &began, &ended, &kernel, &user)) return -1;
    uint64_t ticks = ((uint64_t)began.dwHighDateTime << 32) | began.dwLowDateTime;
    return (int64_t)((ticks - FROM_1601_TO_1970) * 100);
}

static int64_t beginning_of(DWORD number) {
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, number);
    int64_t began = process ? vlad_machine_beginning_of(process) : -1;
    if (process) CloseHandle(process);
    return began;
}

static HANDLE still_running(int32_t number, int64_t began_ns, DWORD rights) {
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION | SYNCHRONIZE | rights, FALSE, (DWORD)number);
    if (!process) return NULL;
    if (vlad_machine_beginning_of(process) == began_ns && WaitForSingleObject(process, 0) == WAIT_TIMEOUT) return process;
    CloseHandle(process);
    return NULL;
}

int32_t vlad_machine_is_running(int32_t number, int64_t began_ns) {
    HANDLE process = still_running(number, began_ns, 0);
    if (process) CloseHandle(process);
    return process ? 1 : 0;
}

int32_t vlad_machine_end_process(int32_t number, int64_t began_ns, int32_t patience_ms) {
    HANDLE process = still_running(number, began_ns, PROCESS_TERMINATE);
    if (!process) return vlad_machine_is_running(number, began_ns) ? refused() : 0;
    TerminateProcess(process, ENDED_BY_US);
    bool has_ended = WaitForSingleObject(process, (DWORD)patience_ms) == WAIT_OBJECT_0;
    CloseHandle(process);
    if (!has_ended) errno = ETIMEDOUT;
    return has_ended ? 0 : -1;
}

int32_t vlad_machine_began_at(int32_t number, int64_t *moment_ns) {
    int64_t moment = beginning_of((DWORD)number);
    if (moment < 0) return refused();
    *moment_ns = moment;
    return 0;
}

static bool is_console_of_windows(const wchar_t *name) {
    return _wcsicmp(name, L"conhost.exe") == 0 || _wcsicmp(name, L"OpenConsole.exe") == 0;
}

int32_t vlad_machine_parent(int32_t number) {
    HANDLE everyone = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (everyone == INVALID_HANDLE_VALUE) return refused();
    int32_t parent = 0;
    PROCESSENTRY32W entry = {.dwSize = sizeof entry};
    for (BOOL is_there = Process32FirstW(everyone, &entry); is_there && parent == 0; is_there = Process32NextW(everyone, &entry)) {
        if (entry.th32ProcessID == (DWORD)number) parent = (int32_t)entry.th32ParentProcessID;
    }
    CloseHandle(everyone);
    return parent;
}

int64_t vlad_machine_children(int32_t number, uint8_t *into, uint64_t room) {
    HANDLE everyone = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (everyone == INVALID_HANDLE_VALUE) return refused();
    int64_t parent_began = beginning_of((DWORD)number);
    int64_t held = 0;
    PROCESSENTRY32W entry = {.dwSize = sizeof entry};
    for (BOOL is_there = Process32FirstW(everyone, &entry); is_there; is_there = Process32NextW(everyone, &entry)) {
        if (entry.th32ParentProcessID != (DWORD)number || is_console_of_windows(entry.szExeFile)) continue;
        int64_t began = beginning_of(entry.th32ProcessID);
        if (began < parent_began || room - (uint64_t)held < 16) continue;
        held += snprintf((char *)into + held, (size_t)(room - (uint64_t)held), "%lu ", entry.th32ProcessID);
    }
    CloseHandle(everyone);
    return held;
}
