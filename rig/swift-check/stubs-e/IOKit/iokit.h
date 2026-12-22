// IOKit/IOKitLib.h: the main-port constant the tree passes to IOKit functions.
#ifndef GOR_STUB_IOKIT_H
#define GOR_STUB_IOKIT_H
typedef unsigned int mach_port_t;
extern const mach_port_t kIOMainPortDefault;
extern const mach_port_t kIOMasterPortDefault;

// IOKit/IOKitLib.h: the service-matching surface Style.swift's GPU reader uses. Declarations only;
// the framework provides the bodies on macOS. CF types are opaque pointers here because this stub
// does not model CoreFoundation's object model.
typedef unsigned int io_object_t;
typedef io_object_t io_service_t;
typedef io_service_t io_registry_entry_t;
typedef int kern_return_t;
typedef unsigned int IOOptionBits;
typedef const void *CFTypeRef;
typedef const void *CFAllocatorRef;
typedef const struct __CFDictionary *CFDictionaryRef;
typedef struct __CFDictionary *CFMutableDictionaryRef;
typedef const struct __CFString *CFStringRef;

extern const CFAllocatorRef kCFAllocatorDefault;

CFMutableDictionaryRef IOServiceMatching(const char *name);
io_service_t IOServiceGetMatchingService(mach_port_t mainPort, CFDictionaryRef matching);
kern_return_t IOObjectRelease(io_object_t object);
CFTypeRef IORegistryEntryCreateCFProperty(io_registry_entry_t entry, CFStringRef key,
                                          CFAllocatorRef allocator, IOOptionBits options);
#endif
