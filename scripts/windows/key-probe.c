#include <windows.h>
#include <stdio.h>

int main(int count, char **words) {
    HANDLE keys = GetStdHandle(STD_INPUT_HANDLE);
    FILE *record = fopen(words[1], "w");
    DWORD mode = count > 2 ? (DWORD)strtoul(words[2], NULL, 16) : 0x2C8;
    SetConsoleMode(keys, mode);
    int one_by_one = count > 3;
    for (int seen = 0; seen < 60;) {
        if (WaitForSingleObject(keys, 6000) != WAIT_OBJECT_0) break;
        if (!one_by_one) Sleep(300);
        INPUT_RECORD heard[32];
        DWORD arrived = 0;
        ReadConsoleInputW(keys, heard, one_by_one ? 1 : 32, &arrived);
        fprintf(record, "read %lu:", arrived);
        for (DWORD at = 0; at < arrived; at++, seen++) {
            KEY_EVENT_RECORD key = heard[at].Event.KeyEvent;
            if (heard[at].EventType == KEY_EVENT) fprintf(record, " [%s %u x%u scan %u char %x state %lx]", key.bKeyDown ? "down" : "up", key.wVirtualKeyCode, key.wRepeatCount, key.wVirtualScanCode, key.uChar.UnicodeChar, key.dwControlKeyState);
            else fprintf(record, " [kind %u]", heard[at].EventType);
        }
        fprintf(record, "\n");
        fflush(record);
    }
    fprintf(record, "end\n");
    return 0;
}
