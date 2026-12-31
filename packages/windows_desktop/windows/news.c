#include <windows.h>
#include <shellapi.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>

#include "wake.h"
#include "words.h"

enum { TELL = WM_APP + 1, HEARD_FROM_NOTICE = WM_APP + 2, NOTICE = 1, PROGRAM_ICON = 1 };

typedef struct {
    wchar_t *title;
    wchar_t *text;
    uint64_t subject;
} News;

static atomic_ullong opened_subject;
static HWND teller;

static NOTIFYICONDATAW notice_of(HWND window) {
    return (NOTIFYICONDATAW){ .cbSize = sizeof(NOTIFYICONDATAW), .hWnd = window, .uID = NOTICE };
}

static HICON own_icon(void) {
    HICON icon = LoadIconW(GetModuleHandleW(NULL), MAKEINTRESOURCEW(PROGRAM_ICON));
    return icon ? icon : LoadIconW(NULL, IDI_APPLICATION);
}

static void forget(News *news) {
    free(news->title);
    free(news->text);
    free(news);
}

static void show(HWND window, const News *news) {
    NOTIFYICONDATAW notice = notice_of(window);
    Shell_NotifyIconW(NIM_DELETE, &notice);
    notice.uFlags = NIF_ICON | NIF_TIP | NIF_MESSAGE | NIF_INFO;
    notice.uCallbackMessage = HEARD_FROM_NOTICE;
    notice.hIcon = own_icon();
    notice.dwInfoFlags = NIIF_USER | NIIF_NOSOUND | NIIF_RESPECT_QUIET_TIME;
    lstrcpynW(notice.szTip, L"Vlad", ARRAYSIZE(notice.szTip));
    if (news->title) lstrcpynW(notice.szInfoTitle, news->title, ARRAYSIZE(notice.szInfoTitle));
    if (news->text) lstrcpynW(notice.szInfo, news->text, ARRAYSIZE(notice.szInfo));
    if (notice.szInfo[0] == 0) lstrcpynW(notice.szInfo, L" ", ARRAYSIZE(notice.szInfo));
    Shell_NotifyIconW(NIM_ADD, &notice);
}

static LRESULT CALLBACK tell(HWND window, UINT message, WPARAM first, LPARAM second) {
    static uint64_t subject;
    if (message == TELL) {
        News *news = (News *)second;
        subject = news->subject;
        show(window, news);
        forget(news);
        return 0;
    }
    if (message == HEARD_FROM_NOTICE && (second == NIN_BALLOONUSERCLICK || second == NIN_BALLOONTIMEOUT)) {
        NOTIFYICONDATAW notice = notice_of(window);
        Shell_NotifyIconW(NIM_DELETE, &notice);
        if (second == NIN_BALLOONUSERCLICK) {
            atomic_store(&opened_subject, subject);
            blood_win_wake_ui();
        }
        return 0;
    }
    return DefWindowProcW(window, message, first, second);
}

static DWORD WINAPI keep_telling(void *ready) {
    WNDCLASSW kind = { .lpfnWndProc = tell, .hInstance = GetModuleHandleW(NULL), .lpszClassName = L"VladNews" };
    RegisterClassW(&kind);
    teller = CreateWindowExW(0, kind.lpszClassName, L"", 0, 0, 0, 0, 0, NULL, NULL, kind.hInstance, NULL);
    SetEvent(ready);
    MSG message;
    while (teller && GetMessageW(&message, NULL, 0, 0) > 0) DispatchMessageW(&message);
    return 0;
}

static BOOL CALLBACK begin_telling(PINIT_ONCE once, void *given, void **kept) {
    (void)once, (void)given, (void)kept;
    HANDLE ready = CreateEventW(NULL, TRUE, FALSE, NULL);
    HANDLE thread = ready ? CreateThread(NULL, 0, keep_telling, ready, 0, NULL) : NULL;
    if (thread) {
        WaitForSingleObject(ready, INFINITE);
        CloseHandle(thread);
    }
    if (ready) CloseHandle(ready);
    return TRUE;
}

uint32_t vlad_windows_tell_news(const uint8_t *title, uint64_t title_length, const uint8_t *text, uint64_t text_length, uint64_t subject) {
    static INIT_ONCE once = INIT_ONCE_STATIC_INIT;
    InitOnceExecuteOnce(&once, begin_telling, NULL, NULL);
    News *news = teller ? calloc(1, sizeof *news) : NULL;
    if (!news) return 0;
    news->title = wide_words(title, title_length);
    news->text = wide_words(text, text_length);
    news->subject = subject;
    if (PostMessageW(teller, TELL, 0, (LPARAM)news)) return 1;
    forget(news);
    return 0;
}

uint64_t vlad_windows_opened_news(void) { return atomic_exchange(&opened_subject, 0); }
