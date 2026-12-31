#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <errno.h>
#include <iphlpapi.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "own_copy.h"
#include "persons.h"

enum { TICK_OF_THE_CLOCK = 156250 };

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

static MIB_TCPTABLE_OWNER_MODULE *connections(void) {
    ULONG bytes = 1 << 18;
    for (int attempt = 0; attempt < 8; attempt++) {
        MIB_TCPTABLE_OWNER_MODULE *table = malloc(bytes);
        if (!table) return NULL;
        DWORD answer = GetExtendedTcpTable(table, &bytes, FALSE, AF_INET, TCP_TABLE_OWNER_MODULE_CONNECTIONS, 0);
        if (answer == NO_ERROR) return table;
        free(table);
        if (answer != ERROR_INSUFFICIENT_BUFFER) return NULL;
        bytes += 1 << 16;
    }
    return NULL;
}

typedef struct {
    int32_t process;
    int64_t connected_at;
} Peer;

static Peer peer_of(SOCKET socket) {
    struct sockaddr_in ours, theirs;
    Peer peer = {0};
    MIB_TCPTABLE_OWNER_MODULE *table = ends_of(socket, &ours, &theirs) ? connections() : NULL;
    for (DWORD at = 0; table && at < table->dwNumEntries && peer.process == 0; at++) {
        const MIB_TCPROW_OWNER_MODULE *row = &table->table[at];
        bool is_their_end = row->dwLocalAddr == theirs.sin_addr.s_addr && (u_short)row->dwLocalPort == theirs.sin_port
            && row->dwRemoteAddr == ours.sin_addr.s_addr && (u_short)row->dwRemotePort == ours.sin_port;
        if (is_their_end) peer = (Peer){(int32_t)row->dwOwningPid, row->liCreateTimestamp.QuadPart};
    }
    free(table);
    return peer;
}

int32_t vlad_machine_peer_process(uint64_t socket) {
    Peer peer = peer_of((SOCKET)socket);
    return peer.process > 0 ? peer.process : refused(ESRCH);
}

static bool was_there_before(HANDLE process, int64_t moment) {
    FILETIME began, ended, in_system, in_program;
    if (!GetProcessTimes(process, &began, &ended, &in_system, &in_program)) return false;
    return (int64_t)(((uint64_t)began.dwHighDateTime << 32) | began.dwLowDateTime) <= moment + TICK_OF_THE_CLOCK;
}

int32_t vlad_machine_own_peer(uint64_t socket) {
    Peer peer = peer_of((SOCKET)socket);
    HANDLE process = peer.process > 0 ? OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, (DWORD)peer.process) : NULL;
    if (!process) return refused(EACCES);
    bool is_own = was_there_before(process, peer.connected_at) && vlad_machine_is_run_by_own_person(process);
    CloseHandle(process);
    return is_own ? peer.process : refused(EACCES);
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
