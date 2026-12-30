#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>

int32_t vlad_machine_unlinked_file(void);

static int written_whole(int file, const uint8_t *bytes, size_t length) {
    while (length > 0) {
        ssize_t written = write(file, bytes, length);
        if (written < 0 && errno == EINTR) continue;
        if (written <= 0) return 0;
        bytes += written;
        length -= (size_t)written;
    }
    return 1;
}

static int copy_of(int memory, size_t length) {
    void *held = mmap(NULL, length, PROT_READ, MAP_SHARED, memory, 0);
    if (held == MAP_FAILED) return -1;
    int file = vlad_machine_unlinked_file();
    if (file >= 0 && !written_whole(file, held, length)) {
        close(file);
        file = -1;
    }
    munmap(held, length);
    return file;
}

int32_t vlad_machine_shared_memory(const char *name, uint64_t most_bytes) {
    int memory = shm_open(name, O_RDONLY, 0);
    if (memory < 0) return -1;
    struct stat facts;
    int file = -1;
    if (fstat(memory, &facts) == 0) {
        if (facts.st_size <= 0 || (uint64_t)facts.st_size > most_bytes) {
            errno = EFBIG;
        } else {
            file = copy_of(memory, (size_t)facts.st_size);
        }
    }
    close(memory);
    return file;
}

int32_t vlad_machine_remove_shared_memory(const char *name) { return shm_unlink(name); }
