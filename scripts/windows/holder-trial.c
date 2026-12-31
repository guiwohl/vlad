#define _CRT_SECURE_NO_WARNINGS
#include <winsock2.h>
#include <windows.h>
#include <limits.h>
#include <stdio.h>

static int threads_left = INT_MAX;

static HANDLE counted_thread(LPSECURITY_ATTRIBUTES who, SIZE_T stack, LPTHREAD_START_ROUTINE work, void *given, DWORD manner, DWORD *number) {
    if (threads_left-- <= 0) return NULL;
    return CreateThread(who, stack, work, given, manner, number);
}

#define CreateThread counted_thread
#include "../../packages/holder/windows/pseudo_terminals.c"
#undef CreateThread

enum { ROOM = 4096, LONG_ROOM = 1 << 16, CELLS = (24 << 16) | 80, SOON_MS = 20000 };

static int failures = 0;

static void expect(bool is_so, const char *what, const char *about) {
    printf("%s: %s %s\n", is_so ? "yes" : "NO", what, about);
    if (!is_so) failures++;
}

static BOOL WINAPI ignore_the_end(DWORD kind) {
    (void)kind;
    Sleep(INFINITE);
    return TRUE;
}

static int say(int count, char **words) {
    FILE *told = fopen(getenv("SAID"), "wb");
    for (int at = 2; at < count; at++) fprintf(told, "[%s]", words[at]);
    fclose(told);
    return 0;
}

static DWORD begin_kin(const char *role, DWORD manner) {
    char own[ROOM], line[ROOM + 64];
    GetModuleFileNameA(NULL, own, ROOM);
    snprintf(line, sizeof line, "\"%s\" %s", own, role);
    STARTUPINFOA how = {.cb = sizeof how};
    PROCESS_INFORMATION started = {0};
    return CreateProcessA(NULL, line, NULL, NULL, FALSE, manner, NULL, NULL, &how, &started) ? started.dwProcessId : 0;
}

static int be_the_root(void) {
    SetConsoleCtrlHandler(ignore_the_end, TRUE);
    DWORD attached = begin_kin("wait", 0);
    DWORD apart = begin_kin("wait", DETACHED_PROCESS | CREATE_NEW_PROCESS_GROUP);
    FILE *told = fopen(getenv("SAID"), "wb");
    fprintf(told, "%lu %lu", attached, apart);
    fclose(told);
    Sleep(INFINITE);
    return 0;
}

static int wait_stubbornly(void) {
    SetConsoleCtrlHandler(ignore_the_end, TRUE);
    Sleep(INFINITE);
    return 0;
}

static void tell(const char *said, const char *mode, const void *bytes, size_t count) {
    FILE *told = fopen(said, mode);
    fwrite(bytes, 1, count, told);
    fclose(told);
}

static int hear_letters(void) {
    static wchar_t heard[LONG_ROOM];
    static char bytes[LONG_ROOM * 3];
    HANDLE keyboard = GetStdHandle(STD_INPUT_HANDLE);
    DWORD total = 0, count = 0;
    SetConsoleMode(keyboard, ENABLE_VIRTUAL_TERMINAL_INPUT);
    tell(getenv("SAID"), "wb", "ready", 5);
    while (total < LONG_ROOM && ReadConsoleW(keyboard, heard + total, LONG_ROOM - total, &count, NULL)) {
        total += count;
        if (total > 0 && heard[total - 1] == 4) break;
    }
    int held = WideCharToMultiByte(CP_UTF8, 0, heard, (int)total, bytes, sizeof bytes, NULL, NULL);
    tell(getenv("SAID"), "wb", bytes, (size_t)held);
    return 0;
}

static int hear_arrows(void) {
    HANDLE keyboard = GetStdHandle(STD_INPUT_HANDLE);
    int arrows = 0, others = 0;
    char said[64];
    SetConsoleMode(keyboard, 0);
    tell(getenv("SAID"), "wb", "ready", 5);
    for (;;) {
        INPUT_RECORD record;
        DWORD count = 0;
        if (!ReadConsoleInputW(keyboard, &record, 1, &count)) break;
        if (record.EventType != KEY_EVENT || !record.Event.KeyEvent.bKeyDown) continue;
        if (record.Event.KeyEvent.uChar.UnicodeChar == 'q') break;
        if (record.Event.KeyEvent.wVirtualKeyCode == VK_UP) arrows += record.Event.KeyEvent.wRepeatCount;
        else others++;
    }
    tell(getenv("SAID"), "wb", said, (size_t)snprintf(said, sizeof said, "%d arrows and %d others", arrows, others));
    return 0;
}

static SOCKET line_for_terminal(SOCKET *near_end) {
    struct sockaddr_in place = {.sin_family = AF_INET, .sin_addr.s_addr = htonl(INADDR_LOOPBACK)};
    int bytes = sizeof place;
    SOCKET door = socket(AF_INET, SOCK_STREAM, 0);
    bind(door, (struct sockaddr *)&place, sizeof place);
    listen(door, 1);
    getsockname(door, (struct sockaddr *)&place, &bytes);
    *near_end = socket(AF_INET, SOCK_STREAM, 0);
    connect(*near_end, (struct sockaddr *)&place, sizeof place);
    SOCKET far_end = accept(door, NULL, NULL);
    closesocket(door);
    return far_end;
}

static int spawn(const char *program, const char *const *words, int count, const char *said, SOCKET *near_end, int32_t *process) {
    uint8_t told[ROOM] = {0}, surroundings[ROOM] = {0};
    char folder[ROOM];
    size_t held = strlen(program) + 1, told_of = 0;
    memcpy(told, program, held);
    for (int at = 0; at < count; at++) {
        memcpy(told + held, words[at], strlen(words[at]) + 1);
        held += strlen(words[at]) + 1;
    }
    const char *root = getenv("SystemRoot");
    told_of += (size_t)sprintf((char *)surroundings + told_of, "SAID=%s", said) + 1;
    told_of += (size_t)sprintf((char *)surroundings + told_of, "SystemRoot=%s", root) + 1;
    told_of += (size_t)sprintf((char *)surroundings + told_of, "PATH=%s\\System32", root) + 1;
    GetCurrentDirectoryA(ROOM, folder);
    return vlad_holder_spawn(told, held, (uint8_t *)folder, strlen(folder) + 1, surroundings, told_of, CELLS, line_for_terminal(near_end), process);
}

static bool has_ended_within(int32_t process, DWORD patience) {
    int32_t kind = 0;
    uint32_t value = 0;
    for (DWORD waited = 0; waited < patience; waited += 50) {
        if (vlad_holder_look_for_end(process, &kind, &value)) return true;
        Sleep(50);
    }
    return false;
}

static void read_said(const char *said, char *into) {
    FILE *told = fopen(said, "rb");
    size_t count = told ? fread(into, 1, ROOM - 1, told) : 0;
    into[count] = 0;
    if (told) fclose(told);
}

static void try_words(const char *folder) {
    static const char *const WORDS[] = {
        "plain", "a&echo x>pwned.txt", "a|echo x>pwned.txt", "a&&echo x>pwned.txt", "<nothing", ">pwned.txt", "a^b", "(a)", "!PATH!", "fix it!",
        "two words&echo x>pwned.txt", "ends in\\", "a&b\\", "", "a;b,c=d", "'q'", "[x]{y}", "~+", "a\tb",
    };
    static const char *const REFUSED[] = {"%PATH%", "a\"b", "a\nb", "a\rb"};
    char script[ROOM], said[ROOM], heard[ROOM], wanted[ROOM];
    snprintf(script, ROOM, "%s\\args.cmd", folder);
    snprintf(said, ROOM, "%s\\said.txt", folder);
    for (size_t at = 0; at < sizeof WORDS / sizeof *WORDS; at++) {
        SOCKET near_end;
        int32_t process = 0;
        const char *words[] = {WORDS[at], "last"};
        remove(said);
        int refused = spawn(script, words, 2, said, &near_end, &process);
        if (!refused) has_ended_within(process, SOON_MS);
        read_said(said, heard);
        snprintf(wanted, ROOM, "[%s][last]", WORDS[at]);
        expect(!refused && strcmp(heard, wanted) == 0, "a script hears as it was said:", WORDS[at]);
        if (strcmp(heard, wanted) != 0) printf("   it heard %s\n", heard);
        expect(GetFileAttributesA("pwned.txt") == INVALID_FILE_ATTRIBUTES, "nothing else ran", "");
        remove("pwned.txt");
        closesocket(near_end);
    }
    for (size_t at = 0; at < sizeof REFUSED / sizeof *REFUSED; at++) {
        SOCKET near_end;
        int32_t process = 0;
        expect(spawn(script, &REFUSED[at], 1, said, &near_end, &process) != 0, "refused for a script:", REFUSED[at]);
        closesocket(near_end);
    }
}

static void try_a_place_that_expands(const char *script) {
    SOCKET near_end;
    int32_t process = 0;
    expect(spawn(script, NULL, 0, "nowhere.txt", &near_end, &process) != 0, "a script is refused at", script);
    closesocket(near_end);
}

static bool is_alive(DWORD number) {
    HANDLE process = OpenProcess(SYNCHRONIZE, FALSE, number);
    bool is_so = process && WaitForSingleObject(process, 0) == WAIT_TIMEOUT;
    if (process) CloseHandle(process);
    return is_so;
}

static void try_closing(const char *own) {
    static const char *const ROLE[] = {"root"};
    SOCKET near_end;
    int32_t process = 0;
    char heard[ROOM] = "";
    DWORD attached = 0, apart = 0;
    remove("kin.txt");
    expect(spawn(own, ROLE, 1, "kin.txt", &near_end, &process) == 0, "a stubborn program begins", "");
    for (int tries = 0; tries < 200 && sscanf(heard, "%lu %lu", &attached, &apart) != 2; tries++) {
        Sleep(50);
        read_said("kin.txt", heard);
    }
    vlad_holder_signal(process, HANGUP);
    Sleep(2000);
    vlad_holder_signal(process, KILL);
    expect(has_ended_within(process, SOON_MS), "its terminal ends", "");
    for (int tries = 0; tries < 200 && is_alive(attached); tries++) Sleep(50);
    expect(!is_alive((DWORD)process) && !is_alive(attached), "who used the terminal ended with it", "");
    expect(is_alive(apart), "who had left the terminal goes on", "");
    HANDLE rest = OpenProcess(PROCESS_TERMINATE, FALSE, apart);
    if (rest) TerminateProcess(rest, 0);
    if (rest) CloseHandle(rest);
    closesocket(near_end);
}

static size_t repeated(char *into, const char *first, const char *unit, size_t bytes, const char *last) {
    size_t held = (size_t)sprintf(into, "%s", first);
    while (held < bytes) held += (size_t)sprintf(into + held, "%s", unit);
    return held + (size_t)sprintf(into + held, "%s", last);
}

static size_t heard_after(const char *own, const char *role, const char *sent, size_t count, char *heard, size_t room) {
    SOCKET near_end;
    int32_t process = 0;
    size_t held = 0;
    remove("heard.txt");
    if (spawn(own, &role, 1, "heard.txt", &near_end, &process) != 0) return 0;
    for (int tries = 0; tries < 400 && GetFileAttributesA("heard.txt") == INVALID_FILE_ATTRIBUTES; tries++) Sleep(50);
    Sleep(500);
    send_whole(near_end, sent, (DWORD)count);
    if (!has_ended_within(process, SOON_MS)) vlad_holder_end(process, 1000);
    FILE *told = fopen("heard.txt", "rb");
    held = told ? fread(heard, 1, room - 1, told) : 0;
    heard[held] = 0;
    if (told) fclose(told);
    closesocket(near_end);
    return held;
}

static void try_long_pastes(const char *own) {
    static const struct {
        const char *first, *unit, *last, *about;
    } PASTES[] = {
        {"a", "\xC3\xA9", "\x04", "accents across every even edge"},
        {"", "\xC3\xA9", "\x04", "accents beside every even edge"},
        {"a", "\xE2\x82\xAC", "\x04", "letters of three bytes"},
        {"a", "\xF0\x9F\x8C\xB1", "\x04", "letters of four bytes"},
        {"\x1b[200~", "line\r", "\x1b[201~\x04", "a paste between its marks"},
    };
    static char sent[LONG_ROOM], heard[LONG_ROOM * 3];
    for (size_t at = 0; at < sizeof PASTES / sizeof *PASTES; at++) {
        size_t count = repeated(sent, PASTES[at].first, PASTES[at].unit, 20000, PASTES[at].last);
        size_t held = heard_after(own, "letters", sent, count, heard, sizeof heard);
        size_t same = 0;
        while (same < held && same < count && sent[same] == heard[same]) same++;
        expect(held == count && same == count, "a long paste arrives whole:", PASTES[at].about);
        if (same != count) printf("   %zu of %zu arrived, the first %zu as they were sent\n", held, count, same);
    }
    for (size_t before = 4090; before < 4096; before++) {
        char about[64];
        size_t count = repeated(sent, "\x1b[200~", "b", before, "\x1b[201~\x04");
        size_t held = heard_after(own, "letters", sent, count, heard, sizeof heard);
        snprintf(about, sizeof about, "with its last mark after %zu bytes", before);
        expect(held == count && memcmp(sent, heard, count) == 0, "a paste keeps its marks", about);
    }
    for (size_t before = 20000; before < 20006; before++) {
        char about[64];
        size_t count = repeated(sent, "\x1b[200~", "b", before, "\x1b[201~\x1b[200~");
        count += repeated(sent + count, "", "c", 9000, "\x1b[201~\x04");
        size_t held = heard_after(own, "letters", sent, count, heard, sizeof heard);
        snprintf(about, sizeof about, "in two long ones, the first of %zu bytes", before);
        expect(held == count && memcmp(sent, heard, count) == 0, "a paste keeps its marks", about);
    }
    for (int shift = 0; shift < 3; shift++) {
        static const char *const FIRST[] = {"", "x", "xx"};
        char wanted[64];
        size_t count = repeated(sent, FIRST[shift], "\x1b[A", 30000, "q");
        heard_after(own, "arrows", sent, count, heard, sizeof heard);
        snprintf(wanted, sizeof wanted, "%zu arrows and %d others", (count - 1 - (size_t)shift) / 3, shift);
        expect(strcmp(heard, wanted) == 0, "keys arrive whole:", wanted);
        if (strcmp(heard, wanted) != 0) printf("   it heard %s\n", heard);
    }
}

static void try_without_threads(const char *own) {
    static const char *const ROLE[] = {"wait"};
    for (int allowed = 0; allowed < 3; allowed++) {
        SOCKET near_end;
        int32_t process = 0;
        char about[64];
        DWORD before = 0, after = 0;
        snprintf(about, sizeof about, "with %d of 3 threads", allowed);
        GetProcessHandleCount(GetCurrentProcess(), &before);
        threads_left = allowed;
        int refused = spawn(own, ROLE, 1, "nowhere.txt", &near_end, &process);
        threads_left = INT_MAX;
        expect(refused != 0, "a terminal is refused", about);
        closesocket(near_end);
        for (int tries = 0; tries < 200 && (tries == 0 || after > before); tries++) {
            Sleep(50);
            GetProcessHandleCount(GetCurrentProcess(), &after);
        }
        printf("handles: %lu before, %lu after\n", before, after);
        expect(allowed == 0 || after <= before, "nothing of it stayed", about);
    }
}

int main(int count, char **words) {
    WSADATA facts;
    if (strcmp(words[1], "say") == 0) return say(count, words);
    if (strcmp(words[1], "root") == 0) return be_the_root();
    if (strcmp(words[1], "wait") == 0) return wait_stubbornly();
    if (strcmp(words[1], "letters") == 0) return hear_letters();
    if (strcmp(words[1], "arrows") == 0) return hear_arrows();
    setvbuf(stdout, NULL, _IONBF, 0);
    WSAStartup(MAKEWORD(2, 2), &facts);
    try_words(words[1]);
    try_a_place_that_expands(words[2]);
    try_closing(words[0]);
    try_long_pastes(words[0]);
    try_without_threads(words[0]);
    printf("%d failures\n", failures);
    return failures > 0;
}
