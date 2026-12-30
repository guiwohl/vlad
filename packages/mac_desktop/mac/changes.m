#import <AppKit/AppKit.h>
#include <fcntl.h>
#include <stdint.h>
#include <unistd.h>

static NSString *const APPEARANCE = @"effectiveAppearance";

typedef struct {
    int read_end;
    int write_end;
} Notices;

static Notices opened_notices(void) {
    int ends[2];
    if (pipe(ends) != 0) return (Notices){ -1, -1 };
    for (int i = 0; i < 2; i++) {
        fcntl(ends[i], F_SETFL, O_NONBLOCK);
        fcntl(ends[i], F_SETFD, FD_CLOEXEC);
    }
    return (Notices){ ends[0], ends[1] };
}

static void give_notice(Notices notices) {
    const uint8_t mark = 1;
    (void)!write(notices.write_end, &mark, sizeof mark);
}

@interface VladAppearanceWatch : NSObject
@property(nonatomic) Notices notices;
@end

@implementation VladAppearanceWatch
- (void)observeValueForKeyPath:(NSString *)path ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    (void)path, (void)object, (void)change, (void)context;
    give_notice(self.notices);
}
@end

uint32_t vlad_mac_is_dark(void) {
    @autoreleasepool {
        if (NSApp == nil) return 1;
        NSAppearanceName nearest = [NSApp.effectiveAppearance bestMatchFromAppearancesWithNames:@[ NSAppearanceNameAqua, NSAppearanceNameDarkAqua ]];
        return [nearest isEqualToString:NSAppearanceNameDarkAqua];
    }
}

int32_t vlad_mac_appearance_notices(void) {
    static VladAppearanceWatch *watch;
    @autoreleasepool {
        if (watch == nil && NSApp != nil) {
            watch = [VladAppearanceWatch new];
            watch.notices = opened_notices();
            [NSApp addObserver:watch forKeyPath:APPEARANCE options:0 context:NULL];
        }
        return watch == nil ? -1 : watch.notices.read_end;
    }
}

uint32_t vlad_mac_reduces_motion(void) {
    @autoreleasepool {
        return NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion;
    }
}

int32_t vlad_mac_motion_notices(void) {
    static dispatch_once_t once;
    static Notices notices;
    dispatch_once(&once, ^{
        notices = opened_notices();
        [NSWorkspace.sharedWorkspace.notificationCenter addObserverForName:NSWorkspaceAccessibilityDisplayOptionsDidChangeNotification
                                                                   object:nil
                                                                    queue:nil
                                                               usingBlock:^(NSNotification *told) {
            (void)told;
            give_notice(notices);
        }];
    });
    return notices.read_end;
}

uint32_t vlad_mac_empty_notices(int32_t descriptor) {
    uint8_t marks[64];
    uint32_t had_any = 0;
    while (read(descriptor, marks, sizeof marks) > 0) had_any = 1;
    return had_any;
}

void vlad_mac_come_forward(void) {
    @autoreleasepool {
        if (NSApp == nil) return;
        for (NSWindow *window in NSApp.windows) {
            if (window.miniaturized) [window deminiaturize:nil];
        }
        [NSApp activateIgnoringOtherApps:YES];
        [NSApp.mainWindow orderFrontRegardless];
    }
}
