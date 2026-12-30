#import <Foundation/Foundation.h>

void vlad_mac_repeat_held_keys(void) {
    @autoreleasepool {
        [NSUserDefaults.standardUserDefaults registerDefaults:@{ @"ApplePressAndHoldEnabled" : @NO }];
    }
}
