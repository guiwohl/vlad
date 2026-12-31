#include <windows.h>
#include <stdatomic.h>
#include <stdint.h>

#include "wake.h"

static const wchar_t *const LOOK = L"Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize";
static const wchar_t *const HABITS = L"Control Panel\\Desktop";

static atomic_bool has_changed_appearance;

uint32_t vlad_windows_is_dark(void) {
    DWORD is_light = 0;
    DWORD bytes = sizeof is_light;
    LSTATUS answer = RegGetValueW(HKEY_CURRENT_USER, LOOK, L"AppsUseLightTheme", RRF_RT_REG_DWORD, NULL, &is_light, &bytes);
    return answer == ERROR_SUCCESS && is_light == 0;
}

uint32_t vlad_windows_reduces_motion(void) {
    BOOL moves = TRUE;
    return SystemParametersInfoW(SPI_GETCLIENTAREAANIMATION, 0, &moves, 0) && !moves;
}

typedef struct {
    HKEY key;
    HANDLE change;
} Watched;

static Watched watched_key(const wchar_t *place) {
    Watched watched = {0};
    if (RegOpenKeyExW(HKEY_CURRENT_USER, place, 0, KEY_NOTIFY, &watched.key) != ERROR_SUCCESS) watched.key = NULL;
    watched.change = CreateEventW(NULL, FALSE, FALSE, NULL);
    return watched;
}

static void ask_for_the_next_change(Watched watched) {
    if (watched.key) RegNotifyChangeKeyValue(watched.key, FALSE, REG_NOTIFY_CHANGE_LAST_SET, watched.change, TRUE);
}

static DWORD WINAPI watch_the_registry(void *given) {
    (void)given;
    Watched watched[] = { watched_key(LOOK), watched_key(HABITS) };
    HANDLE changes[] = { watched[0].change, watched[1].change };
    if (!changes[0] || !changes[1]) return 1;
    for (int at = 0; at < 2; at++) ask_for_the_next_change(watched[at]);
    for (;;) {
        DWORD changed = WaitForMultipleObjects(2, changes, FALSE, INFINITE) - WAIT_OBJECT_0;
        if (changed > 1) return 1;
        ask_for_the_next_change(watched[changed]);
        if (changed == 0) atomic_store(&has_changed_appearance, true);
        blood_win_wake_ui();
    }
}

static BOOL CALLBACK begin_watching(PINIT_ONCE once, void *given, void **kept) {
    (void)once, (void)given, (void)kept;
    HANDLE thread = CreateThread(NULL, 0, watch_the_registry, NULL, 0, NULL);
    if (thread) CloseHandle(thread);
    return TRUE;
}

void vlad_windows_watch_settings(void) {
    static INIT_ONCE once = INIT_ONCE_STATIC_INIT;
    InitOnceExecuteOnce(&once, begin_watching, NULL, NULL);
}

uint32_t vlad_windows_take_changed_appearance(void) { return atomic_exchange(&has_changed_appearance, false); }

static BOOL CALLBACK find_own_window(HWND window, LPARAM found) {
    DWORD process = 0;
    GetWindowThreadProcessId(window, &process);
    if (process != GetCurrentProcessId() || !IsWindowVisible(window) || GetWindow(window, GW_OWNER)) return TRUE;
    *(HWND *)found = window;
    return FALSE;
}

HWND vlad_windows_own_window(void) {
    HWND window = NULL;
    EnumWindows(find_own_window, (LPARAM)&window);
    return window;
}

void vlad_windows_come_forward(void) {
    HWND window = vlad_windows_own_window();
    if (!window) return;
    if (IsIconic(window)) ShowWindow(window, SW_RESTORE);
    SetForegroundWindow(window);
}

void vlad_windows_ring(void) { MessageBeep(MB_OK); }
