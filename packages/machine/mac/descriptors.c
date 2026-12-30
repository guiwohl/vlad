#include <errno.h>
#include <fcntl.h>
#include <libproc.h>
#include <limits.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/event.h>
#include <sys/proc_info.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

#define ALREADY_ENDED 1u

static int refuse_closing(int descriptor, int reason) {
    close(descriptor);
    errno = reason;
    return -1;
}

static int tell_at_once(int queue) {
    struct kevent changes[2];
    EV_SET(&changes[0], ALREADY_ENDED, EVFILT_USER, EV_ADD, 0, 0, NULL);
    EV_SET(&changes[1], ALREADY_ENDED, EVFILT_USER, 0, NOTE_TRIGGER, 0, NULL);
    return kevent(queue, changes, 2, NULL, 0, NULL);
}

int32_t vlad_machine_exit_queue(int32_t process) {
    int queue = kqueue();
    if (queue < 0) return -1;
    struct kevent change;
    EV_SET(&change, (uintptr_t)process, EVFILT_PROC, EV_ADD, NOTE_EXIT, 0, NULL);
    if (kevent(queue, &change, 1, NULL, 0, NULL) == 0) return queue;
    if (errno != ESRCH || tell_at_once(queue) != 0) return refuse_closing(queue, errno);
    return queue;
}

int32_t vlad_machine_unlinked_file(void) {
    char path[PATH_MAX];
    size_t length = confstr(_CS_DARWIN_USER_TEMP_DIR, path, sizeof path);
    static const char name[] = "vlad-handover.XXXXXX";
    if (length == 0 || length + sizeof name > sizeof path) {
        errno = ENAMETOOLONG;
        return -1;
    }
    memcpy(path + length - 1, name, sizeof name);
    int file = mkostemp(path, O_CLOEXEC);
    if (file < 0) return -1;
    if (unlink(path) != 0) return refuse_closing(file, errno);
    return file;
}

static struct proc_fdinfo *descriptors_of(int32_t process, int *count) {
    int room = proc_pidinfo(process, PROC_PIDLISTFDS, 0, NULL, 0);
    if (room <= 0) return NULL;
    struct proc_fdinfo *held = malloc((size_t)room);
    if (!held) return NULL;
    int filled = proc_pidinfo(process, PROC_PIDLISTFDS, 0, held, room);
    *count = filled > 0 ? filled / (int)sizeof *held : 0;
    return held;
}

int64_t vlad_machine_open_files(int32_t process, uint8_t *into, size_t room) {
    int count = 0;
    struct proc_fdinfo *held = descriptors_of(process, &count);
    if (!held) return -1;
    size_t length = 0;
    for (int i = 0; i < count; i++) {
        if (held[i].proc_fdtype != PROX_FDTYPE_VNODE) continue;
        struct vnode_fdinfowithpath file;
        if (proc_pidfdinfo(process, held[i].proc_fd, PROC_PIDFDVNODEPATHINFO, &file, sizeof file) != (int)sizeof file) continue;
        size_t needed = strnlen(file.pvip.vip_path, sizeof file.pvip.vip_path - 1) + 1;
        if (needed > room - length) break;
        memcpy(into + length, file.pvip.vip_path, needed - 1);
        into[length + needed - 1] = 0;
        length += needed;
    }
    free(held);
    return (int64_t)length;
}

int32_t vlad_machine_end_of_output(int32_t process) {
    struct pipe_fdinfo written;
    if (proc_pidfdinfo(process, STDOUT_FILENO, PROC_PIDFDPIPEINFO, &written, sizeof written) != (int)sizeof written) return -1;
    int count = 0;
    struct proc_fdinfo *held = descriptors_of(getpid(), &count);
    if (!held) return -1;
    int found = -1;
    for (int i = 0; i < count && found < 0; i++) {
        if (held[i].proc_fdtype != PROX_FDTYPE_PIPE) continue;
        struct pipe_fdinfo ours;
        if (proc_pidfdinfo(getpid(), held[i].proc_fd, PROC_PIDFDPIPEINFO, &ours, sizeof ours) != (int)sizeof ours) continue;
        if (ours.pipeinfo.pipe_peerhandle == written.pipeinfo.pipe_handle) found = held[i].proc_fd;
    }
    free(held);
    if (found < 0) errno = ENOENT;
    return found;
}

int32_t vlad_machine_peer_process(int32_t socket) {
    pid_t process = 0;
    socklen_t length = sizeof process;
    if (getsockopt(socket, SOL_LOCAL, LOCAL_PEERPID, &process, &length) != 0) return -1;
    if (process <= 0) {
        errno = ESRCH;
        return -1;
    }
    return process;
}
