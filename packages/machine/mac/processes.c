#include <errno.h>
#include <libproc.h>
#include <signal.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/proc_info.h>
#include <sys/sysctl.h>
#include <unistd.h>

#define NANOSECONDS_IN_A_SECOND 1000000000LL
#define NANOSECONDS_IN_A_MICROSECOND 1000LL
#define LOOKS_WHILE_A_PROGRAM_IS_REPLACED 20
#define MICROSECONDS_BETWEEN_LOOKS 500

typedef struct {
    char *bytes;
    size_t length;
    size_t words_begin;
    size_t environment_begin;
} Arguments;

static int refuse(int reason) {
    errno = reason ? reason : ESRCH;
    return -1;
}

static int facts_of(int32_t process, struct proc_bsdinfo *facts) {
    int length = proc_pidinfo(process, PROC_PIDTBSDINFO, 0, facts, sizeof *facts);
    return length == (int)sizeof *facts ? 0 : refuse(errno);
}

int32_t vlad_machine_foreground_leader(int32_t process) {
    struct proc_bsdinfo facts;
    return facts_of(process, &facts) == 0 ? (int32_t)facts.e_tpgid : -1;
}

int32_t vlad_machine_parent(int32_t process) {
    struct proc_bsdinfo facts;
    return facts_of(process, &facts) == 0 ? (int32_t)facts.pbi_ppid : -1;
}

int32_t vlad_machine_began_at(int32_t process, int64_t *moment_ns) {
    struct proc_bsdinfo facts;
    if (facts_of(process, &facts) != 0) return -1;
    *moment_ns = (int64_t)facts.pbi_start_tvsec * NANOSECONDS_IN_A_SECOND + (int64_t)facts.pbi_start_tvusec * NANOSECONDS_IN_A_MICROSECOND;
    return 0;
}

static size_t after_word(const Arguments *told, size_t at) {
    while (at < told->length && told->bytes[at] != 0) at++;
    return at < told->length ? at + 1 : at;
}

static int read_arguments(int32_t process, Arguments *told) {
    int limit = 0;
    size_t room = sizeof limit;
    if (sysctl((int[]){ CTL_KERN, KERN_ARGMAX }, 2, &limit, &room, NULL, 0) != 0) return -1;
    told->length = (size_t)limit;
    told->bytes = malloc(told->length);
    if (!told->bytes) return refuse(ENOMEM);
    int count = 0;
    if (sysctl((int[]){ CTL_KERN, KERN_PROCARGS2, process }, 3, told->bytes, &told->length, NULL, 0) != 0 || told->length < sizeof count) {
        int reason = errno;
        free(told->bytes);
        return refuse(reason);
    }
    memcpy(&count, told->bytes, sizeof count);
    size_t at = after_word(told, sizeof count);
    while (at < told->length && told->bytes[at] == 0) at++;
    told->words_begin = at;
    for (int word = 0; word < count; word++) at = after_word(told, at);
    told->environment_begin = at;
    return 0;
}

static int64_t copy_between(const Arguments *told, size_t from, size_t until, uint8_t *into, size_t room) {
    size_t length = until - from;
    if (length > room) length = room;
    memcpy(into, told->bytes + from, length);
    return (int64_t)length;
}

int64_t vlad_machine_words(int32_t process, uint8_t *into, size_t room) {
    Arguments told;
    if (read_arguments(process, &told) != 0) return -1;
    int64_t length = copy_between(&told, told.words_begin, told.environment_begin, into, room);
    free(told.bytes);
    return length;
}

int64_t vlad_machine_environment(int32_t process, uint8_t *into, size_t room) {
    Arguments told;
    if (read_arguments(process, &told) != 0) return -1;
    size_t end = told.environment_begin;
    while (end < told.length && told.bytes[end] != 0) end = after_word(&told, end);
    int64_t length = copy_between(&told, told.environment_begin, end, into, room);
    free(told.bytes);
    return length;
}

int64_t vlad_machine_folder(int32_t process, uint8_t *into, size_t room) {
    struct proc_vnodepathinfo folders;
    if (proc_pidinfo(process, PROC_PIDVNODEPATHINFO, 0, &folders, sizeof folders) != (int)sizeof folders) return refuse(errno);
    size_t length = strnlen(folders.pvi_cdir.vip_path, sizeof folders.pvi_cdir.vip_path);
    if (length > room) return refuse(ENAMETOOLONG);
    memcpy(into, folders.pvi_cdir.vip_path, length);
    return (int64_t)length;
}

int64_t vlad_machine_children(int32_t process, uint8_t *into, size_t room) {
    pid_t children[1024];
    int count = proc_listchildpids(process, children, sizeof children);
    if (count < 0) return -1;
    size_t length = 0;
    for (int i = 0; i < count && i < 1024; i++) {
        int written = snprintf((char *)into + length, room - length, "%d ", children[i]);
        if (written < 0 || (size_t)written >= room - length) break;
        length += (size_t)written;
    }
    return (int64_t)length;
}

static bool first_region(pid_t process, struct proc_regionwithpathinfo *program) {
    if (proc_pidinfo(process, PROC_PIDREGIONPATHINFO, 0, program, sizeof *program) != (int)sizeof *program) return false;
    if (program->prp_vip.vip_vi.vi_stat.vst_ino != 0) return true;
    errno = ENOENT;
    return false;
}

int32_t vlad_machine_program_file(int32_t process, uint64_t *device, uint64_t *number, int64_t *changed_ns) {
    struct proc_regionwithpathinfo program;
    pid_t asked = process == 0 ? getpid() : process;
    int looks = 0;
    while (!first_region(asked, &program)) {
        int reason = errno;
        if (kill(asked, 0) != 0 || ++looks == LOOKS_WHILE_A_PROGRAM_IS_REPLACED) return refuse(reason);
        usleep(MICROSECONDS_BETWEEN_LOOKS);
    }
    const struct vinfo_stat *file = &program.prp_vip.vip_vi.vi_stat;
    *device = file->vst_dev;
    *number = file->vst_ino;
    *changed_ns = file->vst_ctime * NANOSECONDS_IN_A_SECOND + file->vst_ctimensec;
    return 0;
}
