#include <winsock2.h>
#include <windows.h>
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "own_program.h"

enum { LONGEST_PATH = 32768, NS_IN_A_TICK = 100 };

static const int64_t FROM_1601_TO_1970 = 116444736000000000;

static INIT_ONCE once = INIT_ONCE_STATIC_INIT;
static HANDLE own_program = INVALID_HANDLE_VALUE;

static BOOL CALLBACK open_own_program(PINIT_ONCE which, void *given, void **told) {
    (void)which, (void)given, (void)told;
    wchar_t *path = calloc(LONGEST_PATH, sizeof *path);
    DWORD length = LONGEST_PATH;
    if (path && QueryFullProcessImageNameW(GetCurrentProcess(), 0, path, &length)) {
        own_program = CreateFileW(path, FILE_READ_ATTRIBUTES, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL, OPEN_EXISTING, 0, NULL);
    }
    free(path);
    return TRUE;
}

void vlad_machine_remember_own_program(void) { InitOnceExecuteOnce(&once, open_own_program, NULL, NULL); }

int32_t vlad_machine_own_program_file(uint64_t *device, uint64_t *low, uint64_t *high, int64_t *changed_ns) {
    FILE_ID_INFO name;
    BY_HANDLE_FILE_INFORMATION facts;
    vlad_machine_remember_own_program();
    if (!GetFileInformationByHandleEx(own_program, FileIdInfo, &name, sizeof name) || !GetFileInformationByHandle(own_program, &facts)) {
        errno = ENOENT;
        return -1;
    }
    *device = name.VolumeSerialNumber;
    memcpy(low, name.FileId.Identifier, sizeof *low);
    memcpy(high, name.FileId.Identifier + sizeof *low, sizeof *high);
    int64_t ticks = ((int64_t)facts.ftLastWriteTime.dwHighDateTime << 32) | facts.ftLastWriteTime.dwLowDateTime;
    *changed_ns = (ticks - FROM_1601_TO_1970) * NS_IN_A_TICK;
    return 0;
}
