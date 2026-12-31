#include <winsock2.h>
#include <windows.h>
#include <stdint.h>

#include "wake.h"

static void CALLBACK wake_the_window(void *given, BOOLEAN timed_out) {
    (void)given, (void)timed_out;
    blood_win_wake_ui();
}

static BOOL CALLBACK begin_listening(PINIT_ONCE once, void *given, void **something_came) {
    (void)once, (void)given;
    HANDLE wait = NULL;
    HANDLE event = CreateEventW(NULL, FALSE, FALSE, NULL);
    if (!event) return FALSE;
    if (!RegisterWaitForSingleObject(&wait, event, wake_the_window, NULL, INFINITE, WT_EXECUTEINWAITTHREAD)) {
        CloseHandle(event);
        return FALSE;
    }
    *something_came = event;
    return TRUE;
}

uint32_t vlad_windows_wake_on(uint64_t socket) {
    static INIT_ONCE once = INIT_ONCE_STATIC_INIT;
    void *something_came = NULL;
    if (!InitOnceExecuteOnce(&once, begin_listening, NULL, &something_came)) return 0;
    return WSAEventSelect((SOCKET)socket, something_came, FD_READ | FD_ACCEPT | FD_CLOSE) == 0;
}

uint32_t vlad_windows_wake_no_longer_on(uint64_t socket) { return WSAEventSelect((SOCKET)socket, NULL, 0) == 0; }
