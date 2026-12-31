#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <fcntl.h>
#include <io.h>
#include <stdio.h>

static DWORD WINAPI carry_to_core(void *given) {
    SOCKET core = (SOCKET)given;
    char words[65536];
    for (;;) {
        int heard = _read(0, words, sizeof words);
        if (heard <= 0) break;
        for (int sent = 0; sent < heard;) {
            int gone = send(core, words + sent, heard - sent, 0);
            if (gone <= 0) return 1;
            sent += gone;
        }
    }
    shutdown(core, SD_SEND);
    return 0;
}

int main(int count, char **words) {
    WSADATA started;
    unsigned port = 0;
    if (count != 2 || WSAStartup(MAKEWORD(2, 2), &started)) return 2;
    FILE *door = fopen(words[1], "r");
    if (!door || fscanf(door, "%u", &port) != 1) return 3;
    fclose(door);
    _setmode(0, _O_BINARY);
    _setmode(1, _O_BINARY);
    struct sockaddr_in there = { .sin_family = AF_INET, .sin_port = htons((unsigned short)port), .sin_addr.s_addr = htonl(INADDR_LOOPBACK) };
    SOCKET core = socket(AF_INET, SOCK_STREAM, 0);
    if (connect(core, (struct sockaddr *)&there, sizeof there)) return 4;
    int at_once = 1;
    setsockopt(core, IPPROTO_TCP, TCP_NODELAY, (char *)&at_once, sizeof at_once);
    CloseHandle(CreateThread(NULL, 0, carry_to_core, (void *)core, 0, NULL));
    char said[65536];
    int heard;
    while ((heard = recv(core, said, sizeof said, 0)) > 0) if (_write(1, said, heard) != heard) return 5;
    return 0;
}
