#include <winsock2.h>
#include <windows.h>
#include <errno.h>
#include <stdint.h>
#include <stdlib.h>

static int32_t answer(BOOL is_told) {
    if (is_told) return 0;
    errno = EINVAL;
    return -1;
}

static uint64_t ticks_of(FILETIME time) { return ((uint64_t)time.dwHighDateTime << 32) | time.dwLowDateTime; }

int32_t vlad_meter_processor(uint64_t *busy_ticks, uint64_t *total_ticks) {
    FILETIME idle, kernel, user;
    if (!GetSystemTimes(&idle, &kernel, &user)) return answer(FALSE);
    *total_ticks = ticks_of(kernel) + ticks_of(user);
    *busy_ticks = *total_ticks - ticks_of(idle);
    return 0;
}

int32_t vlad_meter_memory(uint64_t *used_bytes, uint64_t *total_bytes) {
    MEMORYSTATUSEX facts = {.dwLength = sizeof facts};
    if (!GlobalMemoryStatusEx(&facts)) return answer(FALSE);
    *total_bytes = facts.ullTotalPhys;
    *used_bytes = facts.ullTotalPhys - facts.ullAvailPhys;
    return 0;
}

int32_t vlad_meter_disk(const char *place, uint64_t *block_bytes, uint64_t *total, uint64_t *free_blocks, uint64_t *available) {
    ULARGE_INTEGER open_to_person, whole, unused;
    int length = MultiByteToWideChar(CP_UTF8, 0, place, -1, NULL, 0);
    wchar_t *path = length > 0 ? calloc((size_t)length, sizeof *path) : NULL;
    BOOL is_told = path && MultiByteToWideChar(CP_UTF8, 0, place, -1, path, length) > 0 && GetDiskFreeSpaceExW(path, &open_to_person, &whole, &unused);
    free(path);
    if (!is_told) return answer(FALSE);
    *block_bytes = 1;
    *total = whole.QuadPart;
    *free_blocks = unused.QuadPart;
    *available = open_to_person.QuadPart;
    return 0;
}
