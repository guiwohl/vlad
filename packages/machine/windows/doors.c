#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <aclapi.h>
#include <errno.h>
#include <iphlpapi.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "command_line.h"
#include "own_copy.h"

enum { LARGEST_TOKEN_USER = 256 };

static int32_t refused(int reason) {
    errno = reason;
    return -1;
}

static bool ends_of(SOCKET socket, struct sockaddr_in *ours, struct sockaddr_in *theirs) {
    int ours_bytes = sizeof *ours;
    int theirs_bytes = sizeof *theirs;
    return getsockname(socket, (struct sockaddr *)ours, &ours_bytes) == 0 && getpeername(socket, (struct sockaddr *)theirs, &theirs_bytes) == 0
        && ours->sin_family == AF_INET && theirs->sin_family == AF_INET && theirs->sin_addr.s_addr == htonl(INADDR_LOOPBACK);
}

static MIB_TCPTABLE_OWNER_PID *connections(void) {
    ULONG bytes = 1 << 16;
    for (int attempt = 0; attempt < 8; attempt++) {
        MIB_TCPTABLE_OWNER_PID *table = malloc(bytes);
        if (!table) return NULL;
        DWORD answer = GetExtendedTcpTable(table, &bytes, FALSE, AF_INET, TCP_TABLE_OWNER_PID_CONNECTIONS, 0);
        if (answer == NO_ERROR) return table;
        free(table);
        if (answer != ERROR_INSUFFICIENT_BUFFER) return NULL;
        bytes += 1 << 14;
    }
    return NULL;
}

int32_t vlad_machine_peer_process(uint64_t socket) {
    struct sockaddr_in ours, theirs;
    if (!ends_of((SOCKET)socket, &ours, &theirs)) return refused(ENOTCONN);
    MIB_TCPTABLE_OWNER_PID *table = connections();
    if (!table) return refused(ENOMEM);
    int32_t process = 0;
    for (DWORD at = 0; at < table->dwNumEntries && process == 0; at++) {
        const MIB_TCPROW_OWNER_PID *row = &table->table[at];
        bool is_their_end = row->dwLocalAddr == theirs.sin_addr.s_addr && (u_short)row->dwLocalPort == theirs.sin_port
            && row->dwRemoteAddr == ours.sin_addr.s_addr && (u_short)row->dwRemotePort == ours.sin_port;
        if (is_their_end) process = (int32_t)row->dwOwningPid;
    }
    free(table);
    return process > 0 ? process : refused(ESRCH);
}

int32_t vlad_machine_is_listening(int32_t process, uint32_t port) {
    ULONG bytes = 0;
    GetExtendedTcpTable(NULL, &bytes, FALSE, AF_INET, TCP_TABLE_OWNER_PID_LISTENER, 0);
    bytes += 1 << 14;
    MIB_TCPTABLE_OWNER_PID *table = malloc(bytes);
    if (!table) return refused(ENOMEM);
    bool is_told = GetExtendedTcpTable(table, &bytes, FALSE, AF_INET, TCP_TABLE_OWNER_PID_LISTENER, 0) == NO_ERROR;
    int32_t is_listening = 0;
    for (DWORD at = 0; is_told && at < table->dwNumEntries; at++) {
        const MIB_TCPROW_OWNER_PID *row = &table->table[at];
        if (row->dwOwningPid == (DWORD)process && ntohs((u_short)row->dwLocalPort) == port && row->dwLocalAddr == htonl(INADDR_LOOPBACK)) is_listening = 1;
    }
    free(table);
    return is_told ? is_listening : refused(EINVAL);
}

static bool person_of(HANDLE process, uint8_t *user) {
    HANDLE token = NULL;
    DWORD bytes = 0;
    if (!OpenProcessToken(process, TOKEN_QUERY, &token)) return false;
    bool is_told = GetTokenInformation(token, TokenUser, user, LARGEST_TOKEN_USER, &bytes);
    CloseHandle(token);
    return is_told;
}

int32_t vlad_machine_is_same_person(int32_t number) {
    _Alignas(TOKEN_USER) uint8_t own[LARGEST_TOKEN_USER];
    _Alignas(TOKEN_USER) uint8_t other[LARGEST_TOKEN_USER];
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, (DWORD)number);
    if (!process) return refused(EACCES);
    bool are_told = person_of(GetCurrentProcess(), own) && person_of(process, other);
    CloseHandle(process);
    if (!are_told) return refused(EACCES);
    return EqualSid(((TOKEN_USER *)own)->User.Sid, ((TOKEN_USER *)other)->User.Sid) ? 1 : 0;
}

static bool is_a_crowd(PSID person) {
    static const WELL_KNOWN_SID_TYPE CROWDS[] = {
        WinWorldSid, WinBuiltinUsersSid, WinAuthenticatedUserSid, WinInteractiveSid, WinNetworkSid, WinBuiltinGuestsSid, WinAnonymousSid,
    };
    for (size_t at = 0; at < sizeof CROWDS / sizeof *CROWDS; at++) {
        if (IsWellKnownSid(person, CROWDS[at])) return true;
    }
    return false;
}

static bool lets_a_crowd_in(PACL list) {
    if (!list) return true;
    for (DWORD at = 0; at < list->AceCount; at++) {
        void *entry = NULL;
        if (!GetAce(list, at, &entry)) return true;
        const ACCESS_ALLOWED_ACE *allowed = entry;
        if (allowed->Header.AceType == ACCESS_ALLOWED_ACE_TYPE && is_a_crowd((PSID)&allowed->SidStart)) return true;
    }
    return false;
}

int32_t vlad_machine_is_private_place(const char *path) {
    wchar_t *place = vlad_machine_wide(path, strlen(path));
    PSECURITY_DESCRIPTOR description = NULL;
    PACL list = NULL;
    if (!place) return refused(EINVAL);
    DWORD answer = GetNamedSecurityInfoW(place, SE_FILE_OBJECT, DACL_SECURITY_INFORMATION, NULL, NULL, &list, NULL, &description);
    free(place);
    if (answer != ERROR_SUCCESS) return refused(EACCES);
    bool is_private = !lets_a_crowd_in(list);
    LocalFree(description);
    return is_private ? 1 : 0;
}

int32_t vlad_machine_send_at_once(uint64_t socket) {
    BOOL is_wanted = TRUE;
    int answer = setsockopt((SOCKET)socket, IPPROTO_TCP, TCP_NODELAY, (const char *)&is_wanted, sizeof is_wanted);
    return answer == 0 ? 0 : refused(EINVAL);
}

int32_t vlad_machine_await_socket(uint64_t socket, int32_t wants_room, int32_t milliseconds) {
    WSAPOLLFD line = {.fd = (SOCKET)socket, .events = (SHORT)(POLLRDNORM | (wants_room ? POLLWRNORM : 0))};
    int ready = WSAPoll(&line, 1, milliseconds);
    return ready < 0 ? refused(EBADF) : ready;
}

int64_t vlad_machine_own_copy(uint64_t socket) {
    SOCKET copy = own_copy((SOCKET)socket);
    return copy == INVALID_SOCKET ? refused(EMFILE) : (int64_t)copy;
}

typedef struct {
    HANDLE process;
    SOCKET bell;
} Vigil;

static DWORD WINAPI wait_for_the_end(void *given) {
    Vigil *vigil = given;
    WaitForSingleObject(vigil->process, INFINITE);
    closesocket(vigil->bell);
    CloseHandle(vigil->process);
    free(vigil);
    return 0;
}

int32_t vlad_machine_ring_at_end(int32_t number, uint64_t bell) {
    Vigil *vigil = calloc(1, sizeof *vigil);
    if (!vigil) return refused(ENOMEM);
    vigil->process = OpenProcess(SYNCHRONIZE, FALSE, (DWORD)number);
    vigil->bell = vigil->process ? own_copy((SOCKET)bell) : INVALID_SOCKET;
    HANDLE thread = vigil->bell == INVALID_SOCKET ? NULL : CreateThread(NULL, 0, wait_for_the_end, vigil, 0, NULL);
    if (thread) {
        CloseHandle(thread);
        return 0;
    }
    if (vigil->bell != INVALID_SOCKET) closesocket(vigil->bell);
    if (vigil->process) CloseHandle(vigil->process);
    free(vigil);
    return refused(ESRCH);
}
