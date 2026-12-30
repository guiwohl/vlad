#include <CoreServices/CoreServices.h>
#include <dispatch/dispatch.h>
#include <stdatomic.h>
#include <stdio.h>
#include <unistd.h>

static atomic_int queues_made;
static atomic_int queues_released;

static void late(dispatch_queue_t queue, dispatch_block_t work) {
    usleep(300 * 1000);
    dispatch_async(queue, work);
}

static dispatch_queue_t made(const char *name, dispatch_queue_attr_t kind) {
    atomic_fetch_add(&queues_made, 1);
    return dispatch_queue_create(name, kind);
}

static void released(dispatch_queue_t queue) {
    atomic_fetch_add(&queues_released, 1);
    dispatch_release(queue);
}

#define dispatch_async(queue, work) late(queue, work)
#define dispatch_queue_create(name, kind) made(name, kind)
#undef dispatch_release
#define dispatch_release(queue) released(queue)
#include "folder_notices.c"

static void close_one(bool is_overfull) {
    uint64_t handle = 0;
    if (vlad_machine_open_notices(&handle) < 0) return;
    Watcher *watcher = (Watcher *)(uintptr_t)handle;
    if (is_overfull) {
        dispatch_sync(watcher->queue, ^{
            while (!watcher->has_lost) tell(watcher, 1, WRITTEN, "a file");
        });
    }
    vlad_machine_close_notices(handle);
}

int main(void) {
    close_one(false);
    close_one(true);
    usleep(500 * 1000);
    printf("made %d released %d\n", atomic_load(&queues_made), atomic_load(&queues_released));
    return atomic_load(&queues_made) == 2 && atomic_load(&queues_released) == 2 ? 0 : 1;
}
