#define _CRT_SECURE_NO_WARNINGS
#include <stdio.h>
#include <windows.h>

int main(int count, char **words) {
    FILE *told = fopen(words[1], "wb");
    if (!told) return 1;
    char terminal[16] = "none";
    GetEnvironmentVariableA("VLAD_TERMINAL", terminal, sizeof terminal);
    fprintf(told, "%s %lu", terminal, GetCurrentProcessId());
    for (int at = 2; at < count; at++) fprintf(told, " %s", words[at]);
    fputs("\n", told);
    fclose(told);
    Sleep(INFINITE);
}
