#ifndef FinderItemInfo_h
#define FinderItemInfo_h

#include <stdint.h>

typedef struct {
    uint64_t device;
    uint64_t inode;
    int64_t birthSeconds;
    int64_t birthNanoseconds;
    int32_t hasCustomIcon;
    int32_t hasIconData;
    int32_t isDirectory;
} StudioFinderItemInfo;

// Reads an ordinary user-owned directory or single-link file on a writable local APFS volume.
int32_t StudioReadFinderItemInfo(const char *path, StudioFinderItemInfo *info);

// Clears the empty resource fork macOS leaves on a file after its icon is removed.
void StudioRemoveEmptyResourceFork(const char *path);

#endif
