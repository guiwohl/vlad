#pragma once

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <wchar.h>

enum { LONGEST_COMMAND_LINE = 32767 };

wchar_t *vlad_machine_wide(const char *text, size_t bytes);

wchar_t *vlad_machine_line_of(const uint8_t *words, uint64_t bytes);

bool vlad_machine_push_word(wchar_t *line, const wchar_t *word);

bool vlad_machine_push_quoted(wchar_t *line, const wchar_t *word);
