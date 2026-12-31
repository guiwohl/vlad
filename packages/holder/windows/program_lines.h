#ifndef VLAD_HOLDER_PROGRAM_LINES_H
#define VLAD_HOLDER_PROGRAM_LINES_H

#include <windows.h>
#include <stdbool.h>
#include <stdint.h>

enum { LONGEST_LINE = 32767, LONGEST_PATH = 32768 };

wchar_t *vlad_machine_wide(const char *text, size_t bytes);

wchar_t *vlad_holder_full_place(const uint8_t *place, uint64_t bytes);

const wchar_t *vlad_holder_value_in(const wchar_t *environment, const wchar_t *name);

bool vlad_holder_find_program(const wchar_t *name, const wchar_t *folder, const wchar_t *path, wchar_t *into);

bool vlad_holder_is_script(const wchar_t *program);

wchar_t *vlad_holder_line_for(const wchar_t *program, const uint8_t *words, uint64_t bytes);

#endif
