#pragma once

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <wchar.h>

enum { LONGEST_COMMAND_LINE = 32767 };

wchar_t *vlad_machine_wide(const char *text, size_t bytes);

bool vlad_machine_push_word(wchar_t *line, const wchar_t *word);
