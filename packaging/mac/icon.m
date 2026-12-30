#import <AppKit/AppKit.h>

static const CGFloat SHARE_OF_THE_CANVAS = 0.86;

static NSData *drawn(NSImage *picture, NSInteger side) {
    NSBitmapImageRep *canvas = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                                                                      pixelsWide:side
                                                                      pixelsHigh:side
                                                                   bitsPerSample:8
                                                                 samplesPerPixel:4
                                                                        hasAlpha:YES
                                                                        isPlanar:NO
                                                                  colorSpaceName:NSDeviceRGBColorSpace
                                                                     bytesPerRow:0
                                                                    bitsPerPixel:0];
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:canvas];
    NSGraphicsContext.currentContext.imageInterpolation = NSImageInterpolationHigh;
    CGFloat width = side * SHARE_OF_THE_CANVAS;
    CGFloat margin = (side - width) / 2;
    [picture drawInRect:NSMakeRect(margin, margin, width, width)];
    [NSGraphicsContext restoreGraphicsState];
    return [canvas representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
}

int main(int count, const char **words) {
    @autoreleasepool {
        if (count != 3) return 2;
        NSImage *picture = [[NSImage alloc] initWithContentsOfFile:@(words[1])];
        if (!picture) return 1;
        for (NSInteger points = 16; points <= 512; points *= 2) {
            for (NSInteger scale = 1; scale <= 2; scale++) {
                NSString *density = scale == 2 ? @"@2x" : @"";
                NSString *name = [NSString stringWithFormat:@"%s/icon_%ldx%ld%@.png", words[2], (long)points, (long)points, density];
                if (![drawn(picture, points * scale) writeToFile:name atomically:YES]) return 1;
            }
        }
        return 0;
    }
}
