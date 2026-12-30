#import <AppKit/AppKit.h>
#include <stdint.h>
#include <string.h>

typedef enum { NONE_ASKED = 0, WAITING = 1, DISMISSED = 2, CHOSEN = 3 } Answer;

static NSOpenPanel *open_panel;
static NSData *chosen_paths;
static Answer answer = NONE_ASKED;

static NSString *text_of(const uint8_t *bytes, size_t length) {
    return [[NSString alloc] initWithBytes:bytes length:length encoding:NSUTF8StringEncoding];
}

static NSData *paths_of(NSArray<NSURL *> *places) {
    NSMutableData *paths = [NSMutableData data];
    for (NSURL *place in places) {
        const char *path = place.fileSystemRepresentation;
        [paths appendBytes:path length:strlen(path) + 1];
    }
    return paths;
}

uint32_t vlad_mac_ask_for_folders(const uint8_t *title, size_t title_length, const uint8_t *accept, size_t accept_length, uint32_t several) {
    @autoreleasepool {
        if (NSApp == nil || open_panel != nil) return 0;
        NSOpenPanel *panel = [NSOpenPanel openPanel];
        panel.canChooseFiles = NO;
        panel.canChooseDirectories = YES;
        panel.canCreateDirectories = YES;
        panel.allowsMultipleSelection = several != 0;
        panel.message = text_of(title, title_length);
        panel.prompt = text_of(accept, accept_length);
        open_panel = panel;
        answer = WAITING;
        void (^conclude)(NSModalResponse) = ^(NSModalResponse response) {
            if (open_panel != panel) return;
            chosen_paths = response == NSModalResponseOK ? paths_of(panel.URLs) : nil;
            answer = chosen_paths == nil ? DISMISSED : CHOSEN;
            open_panel = nil;
        };
        NSWindow *window = NSApp.mainWindow;
        if (window != nil) {
            [panel beginSheetModalForWindow:window completionHandler:conclude];
        } else {
            [panel beginWithCompletionHandler:conclude];
        }
        return 1;
    }
}

uint32_t vlad_mac_folders_answer(void) {
    Answer told = answer;
    if (told == DISMISSED) answer = NONE_ASKED;
    return told;
}

uint32_t vlad_mac_folders_unheard(void) { return answer != NONE_ASKED; }

uint64_t vlad_mac_copy_folders(uint8_t *into, size_t room) {
    uint64_t length = chosen_paths.length;
    if (length > room) return length;
    memcpy(into, chosen_paths.bytes, length);
    chosen_paths = nil;
    answer = NONE_ASKED;
    return length;
}

void vlad_mac_stop_asking(void) {
    @autoreleasepool {
        NSOpenPanel *panel = open_panel;
        open_panel = nil;
        chosen_paths = nil;
        answer = NONE_ASKED;
        [panel cancel:nil];
    }
}
