#import <CoreText/CoreText.h>
#import <Foundation/Foundation.h>
#include <stdint.h>
#include <string.h>

static BOOL is_monospaced(NSString *family) {
    NSDictionary *wanted = @{ (__bridge id)kCTFontFamilyNameAttribute : family };
    CTFontDescriptorRef descriptor = CTFontDescriptorCreateWithAttributes((__bridge CFDictionaryRef)wanted);
    CTFontRef font = CTFontCreateWithFontDescriptor(descriptor, 12, NULL);
    BOOL monospaced = (CTFontGetSymbolicTraits(font) & kCTFontTraitMonoSpace) != 0;
    CFRelease(font);
    CFRelease(descriptor);
    return monospaced;
}

uint64_t vlad_mac_copy_font_families(uint8_t *into, size_t room) {
    @autoreleasepool {
        NSArray<NSString *> *families = CFBridgingRelease(CTFontManagerCopyAvailableFontFamilyNames());
        NSMutableString *listing = [NSMutableString string];
        for (NSString *family in families) {
            if ([family hasPrefix:@"."]) continue;
            [listing appendFormat:@"%@\t%@\n", family, is_monospaced(family) ? @"100" : @"0"];
        }
        NSData *bytes = [listing dataUsingEncoding:NSUTF8StringEncoding];
        if (bytes.length <= room) memcpy(into, bytes.bytes, bytes.length);
        return bytes.length;
    }
}
