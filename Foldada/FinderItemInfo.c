#include "FinderItemInfo.h"

#include <CoreServices/CoreServices.h>
#include <libkern/OSByteOrder.h>
#include <sys/attr.h>
#include <sys/mount.h>
#include <sys/stat.h>
#include <sys/vnode.h>
#include <sys/xattr.h>
#include <errno.h>
#include <fcntl.h>
#include <mach-o/fat.h>
#include <mach-o/loader.h>
#include <unistd.h>
#include <stdio.h>
#include <string.h>

// macOS leaves this 286-byte fork, with no data and no resource types, after removing a file icon.
static int isEmptyResourceFork(const char *path) {
    unsigned char fork[286];
    if (getxattr(path, XATTR_RESOURCEFORK_NAME, NULL, 0, 0, XATTR_NOFOLLOW) != sizeof(fork)
        || getxattr(path, XATTR_RESOURCEFORK_NAME, fork, sizeof(fork), 0, XATTR_NOFOLLOW) != sizeof(fork)) {
        return 0;
    }
    static const unsigned char header[16] = {0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 30};
    return memcmp(fork, header, sizeof(header)) == 0 && fork[284] == 0xFF && fork[285] == 0xFF;
}

void StudioRemoveEmptyResourceFork(const char *path) {
    if (isEmptyResourceFork(path)) {
        removexattr(path, XATTR_RESOURCEFORK_NAME, XATTR_NOFOLLOW);
    }
}

// Programs and scripts are recognized by content, since names and permissions can mislead.
static int isReadableDocument(const char *path) {
    int file = open(path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC);
    if (file < 0) {
        return 0;
    }
    uint32_t magic = 0;
    ssize_t count = read(file, &magic, sizeof(magic));
    close(file);
    if (count < 0 || (count >= 2 && memcmp(&magic, "#!", 2) == 0)) {
        return 0;
    }
    return count < (ssize_t)sizeof(magic)
        || (magic != MH_MAGIC && magic != MH_CIGAM && magic != MH_MAGIC_64 && magic != MH_CIGAM_64
            && magic != FAT_MAGIC && magic != FAT_CIGAM && magic != FAT_MAGIC_64 && magic != FAT_CIGAM_64);
}

int32_t StudioReadFinderItemInfo(const char *path, StudioFinderItemInfo *info) {
    struct stat item;
    struct statfs volume;
    if (lstat(path, &item) != 0 || statfs(path, &volume) != 0) {
        return 0;
    }
    const int isDirectory = S_ISDIR(item.st_mode);
    if ((!isDirectory && !(S_ISREG(item.st_mode) && item.st_nlink == 1)) || item.st_uid != geteuid()
        || !(item.st_mode & S_IWUSR) || (item.st_flags & (UF_IMMUTABLE | SF_IMMUTABLE | UF_APPEND | SF_APPEND))
        || !(volume.f_flags & MNT_LOCAL) || (volume.f_flags & MNT_RDONLY)
        || strcmp(volume.f_fstypename, "apfs") != 0) {
        return 0;
    }

    struct attrlist request = {
        .bitmapcount = ATTR_BIT_MAP_COUNT,
        .commonattr = ATTR_CMN_OBJTYPE | ATTR_CMN_FNDRINFO
    };
    struct {
        uint32_t length;
        fsobj_type_t type;
        unsigned char finder[32];
    } result = {0};

    if (getattrlist(path, &request, &result, sizeof(result), FSOPT_NOFOLLOW) != 0
        || result.length != sizeof(result)
        || result.type != (isDirectory ? VDIR : VREG)) {
        return 0;
    }

    size_t offset = isDirectory ? offsetof(FolderInfo, finderFlags) : offsetof(FileInfo, finderFlags);
    uint16_t flags;
    memcpy(&flags, result.finder + offset, sizeof(flags));
    flags = OSSwapBigToHostInt16(flags);

    // Folders keep icon data in an "Icon\r" file, files in their resource fork.
    int hasIconData;
    if (isDirectory) {
        char iconPath[PATH_MAX];
        int length = snprintf(iconPath, sizeof(iconPath), "%s/Icon\r", path);
        if (length < 0 || (size_t)length >= sizeof(iconPath)) {
            return 0;
        }
        struct stat icon;
        hasIconData = lstat(iconPath, &icon) == 0;
        if (!hasIconData && errno != ENOENT) {
            return 0;
        }
    } else {
        if (!isReadableDocument(path)) {
            return 0;
        }
        ssize_t size = getxattr(path, XATTR_RESOURCEFORK_NAME, NULL, 0, 0, XATTR_NOFOLLOW);
        if (size < 0 && errno != ENOATTR) {
            return 0;
        }
        hasIconData = size > 0 && !isEmptyResourceFork(path);
    }

    *info = (StudioFinderItemInfo){
        .device = (uint64_t)item.st_dev,
        .inode = item.st_ino,
        .birthSeconds = item.st_birthtimespec.tv_sec,
        .birthNanoseconds = item.st_birthtimespec.tv_nsec,
        .hasCustomIcon = (flags & kHasCustomIcon) != 0,
        .hasIconData = hasIconData,
        .isDirectory = isDirectory,
    };
    return 1;
}
