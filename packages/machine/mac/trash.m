#import <Foundation/Foundation.h>
#include <errno.h>
#include <stdint.h>

int32_t vlad_machine_move_to_trash(const char *path) {
    @autoreleasepool {
        NSURL *place = [NSURL fileURLWithFileSystemRepresentation:path isDirectory:NO relativeToURL:nil];
        NSError *problem = nil;
        if ([NSFileManager.defaultManager trashItemAtURL:place resultingItemURL:nil error:&problem]) return 0;
        NSError *cause = problem.userInfo[NSUnderlyingErrorKey];
        BOOL is_known = [cause.domain isEqualToString:NSPOSIXErrorDomain];
        errno = problem.code == NSFeatureUnsupportedError ? ENOTSUP : is_known ? (int)cause.code : EIO;
        return -1;
    }
}
