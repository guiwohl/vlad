#include <winsock2.h>
#include <windows.h>
#include <errno.h>
#include <shellapi.h>
#include <stdint.h>
#include <stdlib.h>
#include <wchar.h>

int32_t vlad_machine_move_to_trash(const char *path) {
    int length = MultiByteToWideChar(CP_UTF8, 0, path, -1, NULL, 0);
    wchar_t *given = calloc((size_t)length + 1, sizeof *given);
    wchar_t *full = calloc(32769, sizeof *full);
    int32_t answer = -1;
    errno = EINVAL;
    if (given && full && length > 0 && MultiByteToWideChar(CP_UTF8, 0, path, -1, given, length) > 0 && GetFullPathNameW(given, 32768, full, NULL) > 0) {
        SHFILEOPSTRUCTW wanted = {
            .wFunc = FO_DELETE,
            .pFrom = full,
            .fFlags = FOF_ALLOWUNDO | FOF_NOCONFIRMATION | FOF_NOERRORUI | FOF_SILENT | FOF_WANTNUKEWARNING,
        };
        if (SHFileOperationW(&wanted) == 0 && !wanted.fAnyOperationsAborted) answer = 0;
        else errno = EACCES;
    }
    free(given);
    free(full);
    return answer;
}
