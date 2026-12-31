#include <windows.h>
#include <ktmw32.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct { union { BOOLEAN once; DWORD flags; }; HANDLE root; DWORD bytes; wchar_t name[600]; } Renaming;

static DWORD rename_posix(const wchar_t *from, const wchar_t *to, DWORD flags) {
    HANDLE file = CreateFileW(from, DELETE | SYNCHRONIZE, 7, NULL, OPEN_EXISTING, 0, NULL);
    if (file == INVALID_HANDLE_VALUE) return GetLastError();
    Renaming told = {0};
    told.flags = flags;
    wcscpy(told.name, to);
    told.bytes = (DWORD)(wcslen(to) * 2);
    BOOL ok = SetFileInformationByHandle(file, 22, &told, sizeof told);
    DWORD why = ok ? 0 : GetLastError();
    CloseHandle(file);
    return why;
}

static void put(const wchar_t *path, const wchar_t *base, char mark) {
    CopyFileW(base, path, FALSE);
    HANDLE file = CreateFileW(path, FILE_APPEND_DATA, 0, NULL, OPEN_EXISTING, 0, NULL);
    DWORD w;
    WriteFile(file, &mark, 1, &w, NULL);
    CloseHandle(file);
}

static char last(const wchar_t *path) {
    HANDLE file = CreateFileW(path, GENERIC_READ, 7, NULL, OPEN_EXISTING, 0, NULL);
    if (file == INVALID_HANDLE_VALUE) return '-';
    SetFilePointer(file, -1, NULL, FILE_END);
    char c = '?';
    DWORD r;
    ReadFile(file, &c, 1, &r, NULL);
    CloseHandle(file);
    return c;
}

int wmain(int count, wchar_t **words) {
    if (count > 1 && wcscmp(words[1], L"wait") == 0) { Sleep(60000); return 0; }
    wchar_t own[600];
    GetModuleFileNameW(NULL, own, 600);
    CreateDirectoryW(L"place", NULL);
    wchar_t folder[600];
    GetFullPathNameW(L"place", 600, folder, NULL);
    for (int way = 0; way < 6; way++) {
        wchar_t used[700], fresh[700], former[700];
        swprintf(used, 700, L"%ls\\used%d.exe", folder, way);
        swprintf(fresh, 700, L"%ls\\fresh%d.exe", folder, way);
        swprintf(former, 700, L"%ls\\former%d.exe", folder, way);
        put(used, own, '1');
        put(fresh, own, '2');
        wchar_t line[800];
        swprintf(line, 800, L"\"%ls\" wait", used);
        STARTUPINFOW how = {.cb = sizeof how};
        PROCESS_INFORMATION started = {0};
        CreateProcessW(NULL, line, NULL, NULL, FALSE, 0, NULL, NULL, &how, &started);
        Sleep(500);
        DWORD a = 0, b = 0;
        const char *name = "";
        if (way == 0) { name = "posix rename over"; a = rename_posix(fresh, used, 3); }
        if (way == 1) { name = "hard link, posix rename over"; a = CreateHardLinkW(former, used, NULL) ? 0 : GetLastError(); b = rename_posix(fresh, used, 3); }
        if (way == 2) { name = "ReplaceFile"; a = ReplaceFileW(used, fresh, former, 0, NULL, NULL) ? 0 : GetLastError(); }
        if (way == 3) {
            name = "transaction";
            HANDLE t = CreateTransaction(NULL, NULL, 0, 0, 0, 0, NULL);
            a = MoveFileTransactedW(used, former, NULL, NULL, 0, t) ? 0 : GetLastError();
            b = MoveFileTransactedW(fresh, used, NULL, NULL, 0, t) ? 0 : GetLastError();
            if (!CommitTransaction(t)) b = 100000 + GetLastError();
        }
        if (way == 4) { name = "hard link, MoveFileEx over"; a = CreateHardLinkW(former, used, NULL) ? 0 : GetLastError(); b = MoveFileExW(fresh, used, MOVEFILE_REPLACE_EXISTING) ? 0 : GetLastError(); }
        if (way == 5) { name = "hard link, posix delete of the used name"; a = CreateHardLinkW(former, used, NULL) ? 0 : GetLastError(); b = rename_posix(fresh, used, 3 | 0x40); }
        printf("%s: %lu %lu, used %c fresh %c former %c, alive %d\n", name, a, b, last(used), last(fresh), last(former), WaitForSingleObject(started.hProcess, 0) == WAIT_TIMEOUT);
        wchar_t seen[700] = L"?";
        DWORD room = 700;
        BOOL told = QueryFullProcessImageNameW(started.hProcess, 0, seen, &room);
        printf("   it is seen as %ls (%lu), which ends with %c\n", told ? seen : L"nothing", told ? 0 : GetLastError(), told ? last(seen) : '-');
        DeleteFileW(former);
        printf("   the former name can be deleted: %d %lu\n", GetFileAttributesW(former) == INVALID_FILE_ATTRIBUTES, GetLastError());
        TerminateProcess(started.hProcess, 0);
    }
    return 0;
}
