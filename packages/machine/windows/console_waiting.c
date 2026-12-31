#include <winsock2.h>
#include <windows.h>
#include <errno.h>
#include <stdint.h>

static BOOL CALLBACK begin_ringing(PINIT_ONCE once, void *given, void **bell) {
    (void)once, (void)given;
    *bell = CreateEventW(NULL, FALSE, FALSE, NULL);
    return *bell != NULL;
}

static HANDLE bell_of_lines(void) {
    static INIT_ONCE once = INIT_ONCE_STATIC_INIT;
    void *bell = NULL;
    return InitOnceExecuteOnce(&once, begin_ringing, NULL, &bell) ? bell : NULL;
}

int32_t vlad_machine_ring_with(uint64_t socket) {
    HANDLE bell = bell_of_lines();
    if (bell && WSAEventSelect((SOCKET)socket, bell, FD_READ | FD_CLOSE) == 0) return 0;
    errno = EBADF;
    return -1;
}

int32_t vlad_machine_await_console(int32_t milliseconds) {
    HANDLE waited[2] = { bell_of_lines(), GetStdHandle(STD_INPUT_HANDLE) };
    DWORD mode, patience = milliseconds < 0 ? INFINITE : (DWORD)milliseconds;
    DWORD count = GetConsoleMode(waited[1], &mode) ? 2 : 1;
    DWORD ended = waited[0] ? WaitForMultipleObjects(count, waited, FALSE, patience) : WAIT_FAILED;
    if (ended == WAIT_TIMEOUT) return 0;
    if (ended < WAIT_OBJECT_0 + count) return 1;
    errno = EIO;
    return -1;
}
