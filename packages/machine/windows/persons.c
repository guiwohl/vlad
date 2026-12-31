#include "persons.h"
#include <aclapi.h>
#include <errno.h>
#include <sddl.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

#include "command_line.h"

enum { LARGEST_TOKEN_USER = 256, LONGEST_DESCRIPTION = 512 };

typedef struct {
    _Alignas(TOKEN_USER) uint8_t told[LARGEST_TOKEN_USER];
} Person;

static int32_t refused(int reason) {
    errno = reason;
    return -1;
}

static PSID name_of(const Person *person) { return ((const TOKEN_USER *)person->told)->User.Sid; }

static bool person_of(HANDLE process, Person *person) {
    HANDLE token = NULL;
    DWORD bytes = 0;
    if (!OpenProcessToken(process, TOKEN_QUERY, &token)) return false;
    bool is_told = GetTokenInformation(token, TokenUser, person->told, sizeof person->told, &bytes);
    CloseHandle(token);
    return is_told;
}

bool vlad_machine_is_run_by_own_person(HANDLE process) {
    Person own, other;
    return person_of(GetCurrentProcess(), &own) && person_of(process, &other) && EqualSid(name_of(&own), name_of(&other));
}

int32_t vlad_machine_is_same_person(int32_t number) {
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, (DWORD)number);
    if (!process) return refused(EACCES);
    bool is_same = vlad_machine_is_run_by_own_person(process);
    CloseHandle(process);
    return is_same ? 1 : 0;
}

static bool is_trusted(PSID person, const Person *own) {
    return EqualSid(person, name_of(own)) || IsWellKnownSid(person, WinLocalSystemSid) || IsWellKnownSid(person, WinBuiltinAdministratorsSid);
}

static bool lets_only_trusted_in(PACL list, const Person *own) {
    if (!list) return false;
    for (DWORD at = 0; at < list->AceCount; at++) {
        void *entry = NULL;
        if (!GetAce(list, at, &entry)) return false;
        const ACCESS_ALLOWED_ACE *allowed = entry;
        if (allowed->Header.AceType == ACCESS_DENIED_ACE_TYPE) continue;
        if (allowed->Header.AceType != ACCESS_ALLOWED_ACE_TYPE) return false;
        PSID person = (PSID)&allowed->SidStart;
        bool is_for_whoever_makes_a_file = (allowed->Header.AceFlags & INHERIT_ONLY_ACE) && IsWellKnownSid(person, WinCreatorOwnerSid);
        if (!is_for_whoever_makes_a_file && !is_trusted(person, own)) return false;
    }
    return true;
}

int32_t vlad_machine_is_private_place(const char *path) {
    wchar_t *place = vlad_machine_wide(path, strlen(path));
    PSECURITY_DESCRIPTOR description = NULL;
    PSID owner = NULL;
    PACL list = NULL;
    Person own;
    if (!place) return refused(EINVAL);
    DWORD answer = GetNamedSecurityInfoW(place, SE_FILE_OBJECT, OWNER_SECURITY_INFORMATION | DACL_SECURITY_INFORMATION, &owner, NULL, &list, NULL, &description);
    free(place);
    if (answer != ERROR_SUCCESS) return refused(EACCES);
    bool is_private = person_of(GetCurrentProcess(), &own) && owner && is_trusted(owner, &own) && lets_only_trusted_in(list, &own);
    LocalFree(description);
    return is_private ? 1 : 0;
}

static PSECURITY_DESCRIPTOR only_for_the_trusted(void) {
    Person own;
    wchar_t *name = NULL;
    wchar_t said[LONGEST_DESCRIPTION];
    PSECURITY_DESCRIPTOR description = NULL;
    if (!person_of(GetCurrentProcess(), &own) || !ConvertSidToStringSidW(name_of(&own), &name)) return NULL;
    int length = _snwprintf_s(said, LONGEST_DESCRIPTION, _TRUNCATE, L"D:P(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)(A;OICI;FA;;;%ls)", name);
    LocalFree(name);
    if (length < 0 || !ConvertStringSecurityDescriptorToSecurityDescriptorW(said, SDDL_REVISION_1, &description, NULL)) return NULL;
    return description;
}

int32_t vlad_machine_make_private_place(const char *path) {
    wchar_t *place = vlad_machine_wide(path, strlen(path));
    SECURITY_ATTRIBUTES rights = {.nLength = sizeof rights, .lpSecurityDescriptor = place ? only_for_the_trusted() : NULL};
    bool is_made = rights.lpSecurityDescriptor && CreateDirectoryW(place, &rights);
    DWORD reason = rights.lpSecurityDescriptor ? GetLastError() : ERROR_ACCESS_DENIED;
    if (rights.lpSecurityDescriptor) LocalFree(rights.lpSecurityDescriptor);
    free(place);
    if (is_made) return 0;
    return refused(reason == ERROR_ALREADY_EXISTS ? EEXIST : reason == ERROR_PATH_NOT_FOUND ? ENOENT : EACCES);
}
