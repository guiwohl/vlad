#include <CoreServices/CoreServices.h>
#include <dispatch/dispatch.h>
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

enum {
    WRITTEN = 0x2 | 0x8,
    MOVED_AWAY = 0x40,
    MOVED_HERE = 0x80,
    CREATED = 0x100,
    REMOVED = 0x200,
    PLACE_MOVED = 0x800,
    NOTICES_LOST = 0x4000,
    LONGEST_NAME = 255,
    NAME_STEP = 16,
};

static const double LATENCY_SECONDS = 0.01;
static const int64_t RECENTLY_SECONDS = 2;
static const int64_t TELL_AGAIN_NS = 100 * NSEC_PER_MSEC;

typedef struct {
    uint32_t number;
    uint32_t told_as;
    uint32_t link;
    uint32_t name_bytes;
    char name[LONGEST_NAME + 1];
} Notice;

typedef struct {
    int32_t number;
    FSEventStreamEventId since;
    char *path;
    bool is_new;
} Folder;

typedef struct {
    int read_end;
    int write_end;
    dispatch_queue_t queue;
    FSEventStreamRef stream;
    FSEventStreamEventId heard_until;
    Folder *folders;
    size_t count;
    size_t room;
    int32_t last_number;
    bool is_behind;
    bool has_lost;
} Watcher;

static void tell(Watcher *watcher, uint32_t number, uint32_t told_as, const char *name);

static void discard(Watcher *watcher) {
    dispatch_release(watcher->queue);
    free(watcher);
}

static void tell_again(Watcher *watcher) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, TELL_AGAIN_NS), watcher->queue, ^{
        if (watcher->write_end < 0) {
            discard(watcher);
            return;
        }
        watcher->has_lost = false;
        tell(watcher, UINT32_MAX, NOTICES_LOST, "");
    });
}

static void tell(Watcher *watcher, uint32_t number, uint32_t told_as, const char *name) {
    if (watcher->has_lost) return;
    Notice notice = { .number = number, .told_as = told_as };
    size_t length = strnlen(name, LONGEST_NAME);
    memcpy(notice.name, name, length);
    notice.name_bytes = length == 0 ? 0 : (uint32_t)((length / NAME_STEP + 1) * NAME_STEP);
    size_t bytes = offsetof(Notice, name) + notice.name_bytes;
    ssize_t written;
    do written = write(watcher->write_end, &notice, bytes);
    while (written < 0 && errno == EINTR);
    if (written == (ssize_t)bytes) return;
    watcher->has_lost = true;
    tell_again(watcher);
}

static uint32_t what_happened(const char *path, FSEventStreamEventFlags flags) {
    struct stat facts;
    bool is_there = lstat(path, &facts) == 0;
    uint32_t told_as = 0;
    if (!is_there) {
        if (flags & kFSEventStreamEventFlagItemRenamed) return MOVED_AWAY;
        return flags & (kFSEventStreamEventFlagItemRemoved | kFSEventStreamEventFlagItemCreated) ? REMOVED : 0;
    }
    if (flags & kFSEventStreamEventFlagItemRenamed) told_as |= MOVED_HERE;
    if (flags & kFSEventStreamEventFlagItemRemoved) told_as |= CREATED;
    if ((flags & kFSEventStreamEventFlagItemCreated) && time(NULL) - facts.st_birthtimespec.tv_sec <= RECENTLY_SECONDS) told_as |= CREATED;
    if (flags & kFSEventStreamEventFlagItemModified) told_as |= WRITTEN;
    return told_as;
}

static void hear_one(Watcher *watcher, char *path, FSEventStreamEventFlags flags, FSEventStreamEventId moment) {
    const FSEventStreamEventFlags lost =
        kFSEventStreamEventFlagMustScanSubDirs | kFSEventStreamEventFlagUserDropped | kFSEventStreamEventFlagKernelDropped;
    if (flags & lost) {
        tell(watcher, UINT32_MAX, NOTICES_LOST, "");
        return;
    }
    size_t length = strlen(path);
    while (length > 1 && path[length - 1] == '/') path[--length] = 0;
    const FSEventStreamEventFlags gone =
        kFSEventStreamEventFlagRootChanged | kFSEventStreamEventFlagItemRemoved | kFSEventStreamEventFlagItemRenamed;
    if (flags & gone) {
        for (size_t at = 0; at < watcher->count; at++) {
            const char *watched = watcher->folders[at].path;
            bool is_inside = strncmp(watched, path, length) == 0 && (watched[length] == 0 || watched[length] == '/');
            if (is_inside && access(watched, F_OK) != 0) tell(watcher, (uint32_t)watcher->folders[at].number, PLACE_MOVED, "");
        }
    }
    char *slash = strrchr(path, '/');
    if (!slash || slash[1] == 0) return;
    size_t parent = slash == path ? 1 : (size_t)(slash - path);
    for (size_t at = 0; at < watcher->count; at++) {
        const Folder *folder = &watcher->folders[at];
        if (strlen(folder->path) != parent || strncmp(folder->path, path, parent) != 0) continue;
        if (moment != 0 && moment <= folder->since) return;
        uint32_t told_as = what_happened(path, flags);
        if (told_as) tell(watcher, (uint32_t)folder->number, told_as, slash + 1);
        return;
    }
}

static void hear(ConstFSEventStreamRef stream, void *info, size_t count, void *paths, const FSEventStreamEventFlags *flags,
                 const FSEventStreamEventId *moments) {
    (void)stream;
    Watcher *watcher = info;
    for (size_t at = 0; at < count; at++) {
        if (flags[at] & kFSEventStreamEventFlagHistoryDone) continue;
        if (moments[at] > watcher->heard_until) watcher->heard_until = moments[at];
        hear_one(watcher, ((char **)paths)[at], flags[at], moments[at]);
    }
}

static void stop_listening(Watcher *watcher) {
    if (!watcher->stream) return;
    FSEventStreamStop(watcher->stream);
    FSEventStreamInvalidate(watcher->stream);
    FSEventStreamRelease(watcher->stream);
    watcher->stream = NULL;
}

static bool is_covered(const Watcher *watcher, const char *path) {
    for (size_t at = 0; at < watcher->count; at++) {
        const char *above = watcher->folders[at].path;
        size_t length = strlen(above);
        if (strncmp(path, above, length) == 0 && (path[length] == '/' || (length == 1 && path[1] != 0))) return true;
    }
    return false;
}

static void listen_to_folders(Watcher *watcher) {
    watcher->is_behind = false;
    stop_listening(watcher);
    if (watcher->count == 0) return;
    CFMutableArrayRef paths = CFArrayCreateMutable(NULL, 0, &kCFTypeArrayCallBacks);
    FSEventStreamEventId since = UINT64_MAX;
    for (size_t at = 0; at < watcher->count; at++) {
        Folder *folder = &watcher->folders[at];
        if (!folder->is_new && watcher->heard_until > folder->since) folder->since = watcher->heard_until;
        folder->is_new = false;
        if (folder->since < since) since = folder->since;
        if (is_covered(watcher, folder->path)) continue;
        CFStringRef path = CFStringCreateWithFileSystemRepresentation(NULL, folder->path);
        if (!path) continue;
        CFArrayAppendValue(paths, path);
        CFRelease(path);
    }
    FSEventStreamContext context = { .info = watcher };
    const FSEventStreamCreateFlags wanted =
        kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagNoDefer | kFSEventStreamCreateFlagWatchRoot;
    watcher->stream = FSEventStreamCreate(NULL, hear, &context, paths, since, LATENCY_SECONDS, wanted);
    CFRelease(paths);
    if (!watcher->stream) return;
    FSEventStreamSetDispatchQueue(watcher->stream, watcher->queue);
    if (!FSEventStreamStart(watcher->stream)) stop_listening(watcher);
}

static void listen_soon(Watcher *watcher) {
    if (watcher->is_behind) return;
    watcher->is_behind = true;
    dispatch_async(watcher->queue, ^{
        listen_to_folders(watcher);
    });
}

int32_t vlad_machine_open_notices(uint64_t *into) {
    int ends[2];
    if (pipe(ends) != 0) return -1;
    for (int at = 0; at < 2; at++) {
        fcntl(ends[at], F_SETFD, FD_CLOEXEC);
        fcntl(ends[at], F_SETFL, O_NONBLOCK);
    }
    Watcher *watcher = calloc(1, sizeof *watcher);
    if (!watcher) {
        close(ends[0]);
        close(ends[1]);
        errno = ENOMEM;
        return -1;
    }
    watcher->read_end = ends[0];
    watcher->write_end = ends[1];
    watcher->queue = dispatch_queue_create("vlad.folder-notices", DISPATCH_QUEUE_SERIAL);
    *into = (uint64_t)(uintptr_t)watcher;
    return ends[0];
}

static char *real_place(const char *path) {
    int place = open(path, O_EVTONLY | O_DIRECTORY | O_CLOEXEC);
    if (place < 0) return NULL;
    char *real = malloc(PATH_MAX);
    if (real && fcntl(place, F_GETPATH, real) != 0) {
        free(real);
        real = NULL;
    }
    close(place);
    return real;
}

static int32_t remember(Watcher *watcher, char *path) {
    for (size_t at = 0; at < watcher->count; at++) {
        if (strcmp(watcher->folders[at].path, path) != 0) continue;
        free(path);
        return watcher->folders[at].number;
    }
    if (watcher->count == watcher->room) {
        size_t room = watcher->room ? watcher->room * 2 : 16;
        Folder *more = realloc(watcher->folders, room * sizeof *more);
        if (!more) {
            free(path);
            return -1;
        }
        watcher->folders = more;
        watcher->room = room;
    }
    watcher->last_number++;
    watcher->folders[watcher->count++] =
        (Folder){ .number = watcher->last_number, .since = FSEventsGetCurrentEventId(), .path = path, .is_new = true };
    listen_soon(watcher);
    return watcher->last_number;
}

int32_t vlad_machine_notice_folder(uint64_t handle, const char *path) {
    Watcher *watcher = (Watcher *)(uintptr_t)handle;
    char *real = real_place(path);
    if (!real) return -1;
    __block int32_t number = -1;
    dispatch_sync(watcher->queue, ^{
        number = remember(watcher, real);
    });
    if (number < 0) errno = ENOMEM;
    return number;
}

int32_t vlad_machine_forget_folder(uint64_t handle, int32_t number) {
    Watcher *watcher = (Watcher *)(uintptr_t)handle;
    dispatch_sync(watcher->queue, ^{
        for (size_t at = 0; at < watcher->count; at++) {
            if (watcher->folders[at].number != number) continue;
            free(watcher->folders[at].path);
            watcher->folders[at] = watcher->folders[--watcher->count];
            listen_soon(watcher);
            return;
        }
    });
    return 0;
}

int32_t vlad_machine_await_notice(uint64_t handle, int32_t milliseconds) {
    const Watcher *watcher = (const Watcher *)(uintptr_t)handle;
    struct pollfd line = { .fd = watcher->read_end, .events = POLLIN };
    int ready = poll(&line, 1, milliseconds);
    if (ready < 0 && errno == EINTR) return 0;
    return ready;
}

int64_t vlad_machine_read_notices(uint64_t handle, uint8_t *into, uint64_t room) {
    const Watcher *watcher = (const Watcher *)(uintptr_t)handle;
    uint64_t held = 0;
    while (held + sizeof(Notice) <= room) {
        Notice notice;
        ssize_t head = read(watcher->read_end, &notice, offsetof(Notice, name));
        if (head != (ssize_t)offsetof(Notice, name)) break;
        if (notice.name_bytes > 0 && read(watcher->read_end, notice.name, notice.name_bytes) != (ssize_t)notice.name_bytes) break;
        memcpy(into + held, &notice, offsetof(Notice, name) + notice.name_bytes);
        held += offsetof(Notice, name) + notice.name_bytes;
    }
    return (int64_t)held;
}

int32_t vlad_machine_close_notices(uint64_t handle) {
    Watcher *watcher = (Watcher *)(uintptr_t)handle;
    __block bool tells_again = false;
    dispatch_sync(watcher->queue, ^{
        stop_listening(watcher);
        for (size_t at = 0; at < watcher->count; at++) free(watcher->folders[at].path);
        free(watcher->folders);
        watcher->folders = NULL;
        watcher->count = 0;
        close(watcher->read_end);
        close(watcher->write_end);
        watcher->write_end = -1;
        tells_again = watcher->has_lost;
    });
    if (!tells_again) discard(watcher);
    return 0;
}
