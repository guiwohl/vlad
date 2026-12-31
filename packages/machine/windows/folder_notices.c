#include <winsock2.h>
#include <windows.h>
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "own_copy.h"

enum {
    WRITTEN = 0x2 | 0x8,
    MOVED_AWAY = 0x40,
    MOVED_HERE = 0x80,
    CREATED = 0x100,
    REMOVED = 0x200,
    PLACE_MOVED = 0x800,
    NOTICES_LOST = 0x4000,
    LONGEST_NAME = 1023,
    NAME_STEP = 16,
    HEAD_BYTES = 16,
    MOST_WAITING_BYTES = 1 << 20,
    HEARD_BYTES = 1 << 15,
    EVERY_CHANGE = FILE_NOTIFY_CHANGE_FILE_NAME | FILE_NOTIFY_CHANGE_DIR_NAME | FILE_NOTIFY_CHANGE_LAST_WRITE | FILE_NOTIFY_CHANGE_SIZE,
};

typedef struct Watcher Watcher;

typedef struct Folder {
    OVERLAPPED request;
    Watcher *watcher;
    struct Folder *next;
    HANDLE place;
    wchar_t *path;
    int32_t number;
    bool is_leaving;
    _Alignas(8) uint8_t heard[HEARD_BYTES];
} Folder;

struct Watcher {
    CRITICAL_SECTION guard;
    HANDLE port;
    HANDLE listener;
    HANDLE told;
    SOCKET bell;
    SOCKET ear;
    Folder *folders;
    int32_t last_number;
    uint8_t *waiting;
    size_t waiting_bytes;
    bool has_lost;
    bool has_rung;
};

static void ring(Watcher *watcher) {
    SetEvent(watcher->told);
    if (watcher->has_rung || watcher->bell == INVALID_SOCKET) return;
    watcher->has_rung = send(watcher->bell, "!", 1, 0) == 1;
}

static void tell(Watcher *watcher, int32_t number, uint32_t told_as, const char *name) {
    size_t length = strlen(name);
    uint32_t name_bytes = length == 0 ? 0 : (uint32_t)((length / NAME_STEP + 1) * NAME_STEP);
    if (watcher->waiting_bytes + HEAD_BYTES + name_bytes > MOST_WAITING_BYTES) {
        watcher->has_lost = true;
        ring(watcher);
        return;
    }
    uint32_t head[4] = {(uint32_t)number, told_as, 0, name_bytes};
    uint8_t *into = watcher->waiting + watcher->waiting_bytes;
    memcpy(into, head, HEAD_BYTES);
    memset(into + HEAD_BYTES, 0, name_bytes);
    memcpy(into + HEAD_BYTES, name, length);
    watcher->waiting_bytes += HEAD_BYTES + name_bytes;
    ring(watcher);
}

static uint32_t meaning_of(DWORD action) {
    switch (action) {
    case FILE_ACTION_ADDED: return CREATED;
    case FILE_ACTION_REMOVED: return REMOVED;
    case FILE_ACTION_MODIFIED: return WRITTEN;
    case FILE_ACTION_RENAMED_OLD_NAME: return MOVED_AWAY;
    case FILE_ACTION_RENAMED_NEW_NAME: return MOVED_HERE;
    default: return 0;
    }
}

static void hear(Folder *folder, DWORD bytes) {
    if (bytes == 0) {
        folder->watcher->has_lost = true;
        ring(folder->watcher);
        return;
    }
    size_t at = 0;
    for (;;) {
        const FILE_NOTIFY_INFORMATION *change = (const FILE_NOTIFY_INFORMATION *)(const void *)(folder->heard + at);
        char name[LONGEST_NAME + 1] = {0};
        int letters = (int)(change->FileNameLength / sizeof(wchar_t));
        int written = WideCharToMultiByte(CP_UTF8, 0, change->FileName, letters, name, LONGEST_NAME, NULL, NULL);
        if (written > 0) tell(folder->watcher, folder->number, meaning_of(change->Action), name);
        if (change->NextEntryOffset == 0) return;
        at += change->NextEntryOffset;
    }
}

static bool listen_again(Folder *folder) {
    memset(&folder->request, 0, sizeof folder->request);
    return ReadDirectoryChangesW(folder->place, folder->heard, HEARD_BYTES, FALSE, EVERY_CHANGE, NULL, &folder->request, NULL);
}

static void discard(Folder *folder) {
    if (folder->place != INVALID_HANDLE_VALUE) CloseHandle(folder->place);
    free(folder->path);
    free(folder);
}

static void remove_folder(Folder *folder) {
    Folder **link = &folder->watcher->folders;
    while (*link && *link != folder) link = &(*link)->next;
    if (*link) *link = folder->next;
    discard(folder);
}

static DWORD WINAPI listen_to_folders(void *given) {
    Watcher *watcher = given;
    for (;;) {
        DWORD bytes = 0;
        ULONG_PTR key = 0;
        OVERLAPPED *request = NULL;
        BOOL is_heard = GetQueuedCompletionStatus(watcher->port, &bytes, &key, &request, INFINITE);
        EnterCriticalSection(&watcher->guard);
        if (request) {
            Folder *folder = CONTAINING_RECORD(request, Folder, request);
            if (folder->is_leaving) remove_folder(folder);
            else {
                if (is_heard) hear(folder, bytes);
                if (!is_heard || !listen_again(folder)) {
                    tell(watcher, folder->number, PLACE_MOVED, "");
                    remove_folder(folder);
                }
            }
        }
        bool is_over = key == 1 && !request;
        bool is_empty = watcher->folders == NULL;
        LeaveCriticalSection(&watcher->guard);
        if (is_over && is_empty) return 0;
        if (is_over) PostQueuedCompletionStatus(watcher->port, 0, 1, NULL);
    }
}

static void release(Watcher *watcher) {
    if (watcher->listener) CloseHandle(watcher->listener);
    if (watcher->port) CloseHandle(watcher->port);
    if (watcher->told) CloseHandle(watcher->told);
    if (watcher->bell != INVALID_SOCKET) closesocket(watcher->bell);
    if (watcher->ear != INVALID_SOCKET) closesocket(watcher->ear);
    DeleteCriticalSection(&watcher->guard);
    free(watcher->waiting);
    free(watcher);
}

int32_t vlad_machine_open_notices(uint64_t bell, uint64_t ear, uint64_t *into) {
    Watcher *watcher = calloc(1, sizeof *watcher);
    if (!watcher) {
        errno = ENOMEM;
        return -1;
    }
    InitializeCriticalSection(&watcher->guard);
    watcher->bell = bell ? own_copy((SOCKET)bell) : INVALID_SOCKET;
    watcher->ear = ear ? own_copy((SOCKET)ear) : INVALID_SOCKET;
    bool can_ring = !bell || (watcher->bell != INVALID_SOCKET && watcher->ear != INVALID_SOCKET);
    watcher->waiting = malloc(MOST_WAITING_BYTES);
    watcher->port = CreateIoCompletionPort(INVALID_HANDLE_VALUE, NULL, 0, 1);
    watcher->told = CreateEventW(NULL, TRUE, FALSE, NULL);
    if (can_ring && watcher->waiting && watcher->port && watcher->told) {
        watcher->listener = CreateThread(NULL, 0, listen_to_folders, watcher, 0, NULL);
    }
    if (!watcher->listener) {
        release(watcher);
        errno = ENOMEM;
        return -1;
    }
    *into = (uint64_t)(uintptr_t)watcher;
    return 0;
}

static wchar_t *wide(const char *path) {
    int length = MultiByteToWideChar(CP_UTF8, 0, path, -1, NULL, 0);
    wchar_t *text = length > 0 ? calloc((size_t)length, sizeof *text) : NULL;
    if (text) MultiByteToWideChar(CP_UTF8, 0, path, -1, text, length);
    return text;
}

static Folder *followed(Watcher *watcher, const wchar_t *path) {
    for (Folder *folder = watcher->folders; folder; folder = folder->next) {
        if (!folder->is_leaving && _wcsicmp(folder->path, path) == 0) return folder;
    }
    return NULL;
}

static Folder *begin_following(Watcher *watcher, wchar_t *path) {
    Folder *folder = calloc(1, sizeof *folder);
    if (!folder) {
        free(path);
        return NULL;
    }
    folder->watcher = watcher;
    folder->path = path;
    folder->place = CreateFileW(path, FILE_LIST_DIRECTORY, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL, OPEN_EXISTING,
                                FILE_FLAG_BACKUP_SEMANTICS | FILE_FLAG_OVERLAPPED, NULL);
    if (folder->place == INVALID_HANDLE_VALUE || !CreateIoCompletionPort(folder->place, watcher->port, 0, 0) || !listen_again(folder)) {
        discard(folder);
        return NULL;
    }
    folder->number = ++watcher->last_number;
    folder->next = watcher->folders;
    watcher->folders = folder;
    return folder;
}

int32_t vlad_machine_notice_folder(uint64_t handle, const char *path) {
    Watcher *watcher = (Watcher *)(uintptr_t)handle;
    wchar_t *place = wide(path);
    if (!place) {
        errno = ENOMEM;
        return -1;
    }
    EnterCriticalSection(&watcher->guard);
    Folder *folder = followed(watcher, place);
    if (folder) free(place);
    else folder = begin_following(watcher, place);
    int32_t number = folder ? folder->number : -1;
    LeaveCriticalSection(&watcher->guard);
    if (number < 0) errno = ENOENT;
    return number;
}

static void leave(Folder *folder) {
    if (folder->is_leaving) return;
    folder->is_leaving = true;
    CancelIoEx(folder->place, &folder->request);
}

int32_t vlad_machine_forget_folder(uint64_t handle, int32_t number) {
    Watcher *watcher = (Watcher *)(uintptr_t)handle;
    EnterCriticalSection(&watcher->guard);
    for (Folder *folder = watcher->folders; folder; folder = folder->next) {
        if (folder->number == number) leave(folder);
    }
    LeaveCriticalSection(&watcher->guard);
    return 0;
}

int32_t vlad_machine_await_notice(uint64_t handle, int32_t milliseconds) {
    Watcher *watcher = (Watcher *)(uintptr_t)handle;
    return WaitForSingleObject(watcher->told, milliseconds < 0 ? INFINITE : (DWORD)milliseconds) == WAIT_OBJECT_0 ? 1 : 0;
}

static void silence(Watcher *watcher) {
    char rung = 0;
    if (watcher->has_rung) recv(watcher->ear, &rung, 1, 0);
    watcher->has_rung = false;
}

static size_t whole_notices(const uint8_t *waiting, size_t waiting_bytes, uint64_t room) {
    size_t held = 0;
    while (held < waiting_bytes) {
        uint32_t head[4];
        memcpy(head, waiting + held, HEAD_BYTES);
        size_t next = held + HEAD_BYTES + head[3];
        if (next > room) break;
        held = next;
    }
    return held;
}

int64_t vlad_machine_read_notices(uint64_t handle, uint8_t *into, uint64_t room) {
    Watcher *watcher = (Watcher *)(uintptr_t)handle;
    EnterCriticalSection(&watcher->guard);
    if (watcher->has_lost && watcher->waiting_bytes + HEAD_BYTES <= MOST_WAITING_BYTES) {
        watcher->has_lost = false;
        tell(watcher, -1, NOTICES_LOST, "");
    }
    size_t held = whole_notices(watcher->waiting, watcher->waiting_bytes, room);
    memcpy(into, watcher->waiting, held);
    memmove(watcher->waiting, watcher->waiting + held, watcher->waiting_bytes - held);
    watcher->waiting_bytes -= held;
    if (watcher->waiting_bytes == 0) {
        ResetEvent(watcher->told);
        silence(watcher);
    }
    LeaveCriticalSection(&watcher->guard);
    return (int64_t)held;
}

int32_t vlad_machine_close_notices(uint64_t handle) {
    Watcher *watcher = (Watcher *)(uintptr_t)handle;
    EnterCriticalSection(&watcher->guard);
    for (Folder *folder = watcher->folders; folder; folder = folder->next) leave(folder);
    LeaveCriticalSection(&watcher->guard);
    PostQueuedCompletionStatus(watcher->port, 0, 1, NULL);
    WaitForSingleObject(watcher->listener, INFINITE);
    release(watcher);
    return 0;
}
