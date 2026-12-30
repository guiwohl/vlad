#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOKitLib.h>
#include <errno.h>
#include <mach/mach.h>
#include <mach/mach_host.h>
#include <stdint.h>
#include <sys/mount.h>
#include <sys/sysctl.h>

static int refuse(void) {
    errno = ENOTSUP;
    return -1;
}

int32_t vlad_meter_disk(const char *place, uint64_t *block_bytes, uint64_t *total, uint64_t *free_blocks, uint64_t *available) {
    struct statfs facts;
    if (statfs(place, &facts) != 0) return -1;
    *block_bytes = facts.f_bsize;
    *total = facts.f_blocks;
    *free_blocks = facts.f_bfree;
    *available = facts.f_bavail;
    return 0;
}

int32_t vlad_meter_processor(uint64_t *busy_ticks, uint64_t *total_ticks) {
    mach_port_t host = mach_host_self();
    host_cpu_load_info_data_t load;
    mach_msg_type_number_t count = HOST_CPU_LOAD_INFO_COUNT;
    kern_return_t told = host_statistics(host, HOST_CPU_LOAD_INFO, (host_info_t)&load, &count);
    mach_port_deallocate(mach_task_self(), host);
    if (told != KERN_SUCCESS) return refuse();
    uint64_t busy = (uint64_t)load.cpu_ticks[CPU_STATE_USER] + load.cpu_ticks[CPU_STATE_SYSTEM] + load.cpu_ticks[CPU_STATE_NICE];
    *busy_ticks = busy;
    *total_ticks = busy + load.cpu_ticks[CPU_STATE_IDLE];
    return 0;
}

int32_t vlad_meter_memory(uint64_t *used_bytes, uint64_t *total_bytes) {
    size_t room = sizeof *total_bytes;
    if (sysctlbyname("hw.memsize", total_bytes, &room, NULL, 0) != 0) return -1;
    mach_port_t host = mach_host_self();
    vm_size_t page = 0;
    vm_statistics64_data_t pages;
    mach_msg_type_number_t count = HOST_VM_INFO64_COUNT;
    kern_return_t sized = host_page_size(host, &page);
    kern_return_t told = host_statistics64(host, HOST_VM_INFO64, (host_info64_t)&pages, &count);
    mach_port_deallocate(mach_task_self(), host);
    if (sized != KERN_SUCCESS || told != KERN_SUCCESS) return refuse();
    uint64_t of_programs = pages.internal_page_count > pages.purgeable_count ? pages.internal_page_count - pages.purgeable_count : 0;
    *used_bytes = (of_programs + pages.wire_count + pages.compressor_page_count) * (uint64_t)page;
    return 0;
}

static int utilisation_of(io_registry_entry_t accelerator, uint32_t *percent) {
    CFTypeRef statistics = IORegistryEntryCreateCFProperty(accelerator, CFSTR("PerformanceStatistics"), kCFAllocatorDefault, 0);
    if (!statistics) return 0;
    int32_t told = -1;
    if (CFGetTypeID(statistics) == CFDictionaryGetTypeID()) {
        CFTypeRef figure = CFDictionaryGetValue(statistics, CFSTR("Device Utilization %"));
        if (figure && CFGetTypeID(figure) == CFNumberGetTypeID()) CFNumberGetValue(figure, kCFNumberSInt32Type, &told);
    }
    CFRelease(statistics);
    if (told < 0) return 0;
    *percent = (uint32_t)told;
    return 1;
}

int32_t vlad_meter_graphics(uint32_t *percent) {
    io_iterator_t accelerators = 0;
    if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &accelerators) != KERN_SUCCESS) return refuse();
    int found = 0;
    uint32_t busiest = 0;
    io_registry_entry_t accelerator;
    while ((accelerator = IOIteratorNext(accelerators))) {
        uint32_t load = 0;
        if (utilisation_of(accelerator, &load)) {
            found = 1;
            if (load > busiest) busiest = load;
        }
        IOObjectRelease(accelerator);
    }
    IOObjectRelease(accelerators);
    if (!found) return refuse();
    *percent = busiest;
    return 0;
}
