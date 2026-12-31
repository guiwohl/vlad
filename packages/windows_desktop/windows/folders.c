#include <windows.h>
#include <shobjidl.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "wake.h"
#include "words.h"

typedef enum { NONE_ASKED = 0, WAITING = 1, DISMISSED = 2, CHOSEN = 3 } Answer;

typedef struct {
    wchar_t *title;
    wchar_t *accept;
    HWND owner;
    bool several;
    uint64_t number;
} Question;

typedef struct {
    char *text;
    size_t length;
} Paths;

HWND vlad_windows_own_window(void);

static SRWLOCK guard = SRWLOCK_INIT;
static Answer answer = NONE_ASKED;
static Paths chosen;
static uint64_t latest_question;
static DWORD asking_thread;

static void forget_question(Question *question) {
    free(question->title);
    free(question->accept);
    free(question);
}

static bool add_path(Paths *paths, IShellItem *item) {
    wchar_t *place = NULL;
    if (FAILED(IShellItem_GetDisplayName(item, SIGDN_FILESYSPATH, &place))) return false;
    int bytes = WideCharToMultiByte(CP_UTF8, 0, place, -1, NULL, 0, NULL, NULL);
    char *longer = bytes > 0 ? realloc(paths->text, paths->length + (size_t)bytes) : NULL;
    if (longer) {
        WideCharToMultiByte(CP_UTF8, 0, place, -1, longer + paths->length, bytes, NULL, NULL);
        paths->text = longer;
        paths->length += (size_t)bytes;
    }
    CoTaskMemFree(place);
    return longer != NULL;
}

static Paths paths_shown(IFileOpenDialog *panel) {
    Paths paths = {0};
    IShellItemArray *items = NULL;
    DWORD count = 0;
    if (FAILED(IFileOpenDialog_GetResults(panel, &items))) return paths;
    IShellItemArray_GetCount(items, &count);
    for (DWORD at = 0; at < count; at++) {
        IShellItem *item = NULL;
        if (FAILED(IShellItemArray_GetItemAt(items, at, &item))) continue;
        add_path(&paths, item);
        IShellItem_Release(item);
    }
    IShellItemArray_Release(items);
    return paths;
}

static Paths folders_picked(const Question *question) {
    Paths paths = {0};
    IFileOpenDialog *panel = NULL;
    if (FAILED(CoCreateInstance(&CLSID_FileOpenDialog, NULL, CLSCTX_INPROC_SERVER, &IID_IFileOpenDialog, (void **)&panel))) return paths;
    FILEOPENDIALOGOPTIONS options = 0;
    IFileOpenDialog_GetOptions(panel, &options);
    options |= FOS_PICKFOLDERS | FOS_FORCEFILESYSTEM | FOS_PATHMUSTEXIST | FOS_NOCHANGEDIR | (question->several ? FOS_ALLOWMULTISELECT : 0);
    IFileOpenDialog_SetOptions(panel, options);
    if (question->title) IFileOpenDialog_SetTitle(panel, question->title);
    if (question->accept) IFileOpenDialog_SetOkButtonLabel(panel, question->accept);
    if (SUCCEEDED(IFileOpenDialog_Show(panel, question->owner))) paths = paths_shown(panel);
    IFileOpenDialog_Release(panel);
    return paths;
}

static DWORD WINAPI ask(void *given) {
    Question *question = given;
    bool is_ready = SUCCEEDED(CoInitializeEx(NULL, COINIT_APARTMENTTHREADED | COINIT_DISABLE_OLE1DDE));
    Paths picked = is_ready ? folders_picked(question) : (Paths){0};
    if (is_ready) CoUninitialize();
    AcquireSRWLockExclusive(&guard);
    bool is_wanted = question->number == latest_question && answer == WAITING;
    if (is_wanted) {
        free(chosen.text);
        chosen = picked;
        answer = picked.length > 0 ? CHOSEN : DISMISSED;
        asking_thread = 0;
    }
    ReleaseSRWLockExclusive(&guard);
    if (!is_wanted) free(picked.text);
    forget_question(question);
    blood_win_wake_ui();
    return 0;
}

uint32_t vlad_windows_ask_for_folders(const uint8_t *title, uint64_t title_length, const uint8_t *accept, uint64_t accept_length, uint32_t several) {
    Question *question = calloc(1, sizeof *question);
    if (!question) return 0;
    question->title = wide_words(title, title_length);
    question->accept = wide_words(accept, accept_length);
    question->owner = vlad_windows_own_window();
    question->several = several != 0;
    AcquireSRWLockExclusive(&guard);
    HANDLE thread = NULL;
    if (answer != WAITING) {
        question->number = ++latest_question;
        answer = WAITING;
        thread = CreateThread(NULL, 0, ask, question, 0, &asking_thread);
        if (!thread) answer = NONE_ASKED;
    }
    ReleaseSRWLockExclusive(&guard);
    if (!thread) {
        forget_question(question);
        return 0;
    }
    CloseHandle(thread);
    return 1;
}

uint32_t vlad_windows_folders_answer(void) {
    AcquireSRWLockExclusive(&guard);
    Answer told = answer;
    if (told == DISMISSED) answer = NONE_ASKED;
    ReleaseSRWLockExclusive(&guard);
    return told;
}

uint64_t vlad_windows_copy_folders(uint8_t *into, uint64_t room) {
    AcquireSRWLockExclusive(&guard);
    uint64_t length = chosen.length;
    if (length <= room) {
        if (length > 0) memcpy(into, chosen.text, length);
        free(chosen.text);
        chosen = (Paths){0};
        answer = NONE_ASKED;
    }
    ReleaseSRWLockExclusive(&guard);
    return length;
}

static BOOL CALLBACK dismiss(HWND window, LPARAM given) {
    (void)given;
    PostMessageW(window, WM_CLOSE, 0, 0);
    return TRUE;
}

void vlad_windows_stop_asking(void) {
    AcquireSRWLockExclusive(&guard);
    DWORD thread = asking_thread;
    asking_thread = 0;
    answer = NONE_ASKED;
    free(chosen.text);
    chosen = (Paths){0};
    ReleaseSRWLockExclusive(&guard);
    if (thread) EnumThreadWindows(thread, dismiss, 0);
}
