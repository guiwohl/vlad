#pragma once

#include <winsock2.h>
#include <windows.h>

static inline SOCKET own_copy(SOCKET socket) {
    WSAPROTOCOL_INFOW description;
    if (WSADuplicateSocketW(socket, GetCurrentProcessId(), &description) != 0) return INVALID_SOCKET;
    return WSASocketW(FROM_PROTOCOL_INFO, FROM_PROTOCOL_INFO, FROM_PROTOCOL_INFO, &description, 0, WSA_FLAG_OVERLAPPED | WSA_FLAG_NO_HANDLE_INHERIT);
}
