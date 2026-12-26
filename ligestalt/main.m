// ligestalt — MobileGestalt ArtworkDeviceSubType editor helper.
//
// Runs setuid root (postinst chmod 6755) so the Settings prefs bundle
// can edit the MobileGestalt cache plist, which the Preferences
// sandbox cannot write. Only one value is touched:
// CacheExtra -> "oPeik/9e8lQWMszEjbPzng" (ArtworkTraits) ->
// ArtworkDeviceSubType. Setting it to 2556 (iPhone 14 Pro) makes iOS
// itself show the Dynamic Island, so no VisibleIsland-style tweak is
// needed; 2436 enables iPhone X gestures.
//
// Usage:
//   ligestalt get          print current subtype
//   ligestalt set <value>  back up the original once, then set
//   ligestalt restore      set back the backed-up original
//
// Exit code 0 on success; errors go to stderr.

#import <Foundation/Foundation.h>
#include <sys/stat.h>
#include <unistd.h>

static NSString *const kGestaltPath =
    @"/var/containers/Shared/SystemGroup/systemgroup.com.apple.mobilegestaltcache"
     "/Library/Caches/com.apple.MobileGestalt.plist";
static NSString *const kArtworkTraitsKey = @"oPeik/9e8lQWMszEjbPzng";
static NSString *const kBackupPath =
    @"/var/mobile/Library/LilIsla8/original-subtype";

static NSMutableDictionary *LoadGestalt(void) {
    NSData *data = [NSData dataWithContentsOfFile:kGestaltPath];
    if (!data) {
        return nil;
    }
    id plist = [NSPropertyListSerialization propertyListWithData:data
                                                           options:NSPropertyListMutableContainersAndLeaves
                                                            format:NULL
                                                             error:NULL];
    return [plist isKindOfClass:[NSMutableDictionary class]] ? plist : nil;
}

static NSMutableDictionary *ArtworkTraits(NSMutableDictionary *gestalt) {
    id cacheExtra = gestalt[@"CacheExtra"];
    if (![cacheExtra isKindOfClass:[NSMutableDictionary class]]) {
        return nil;
    }
    id traits = cacheExtra[kArtworkTraitsKey];
    return [traits isKindOfClass:[NSMutableDictionary class]] ? traits : nil;
}

static NSNumber *CurrentSubtype(void) {
    NSMutableDictionary *traits = ArtworkTraits(LoadGestalt());
    id value = traits[@"ArtworkDeviceSubType"];
    return [value isKindOfClass:[NSNumber class]] ? value : nil;
}

static BOOL WriteGestalt(NSMutableDictionary *gestalt) {
    struct stat st;
    BOOL haveStat = stat(kGestaltPath.fileSystemRepresentation, &st) == 0;

    NSError *error = nil;
    NSData *data = [NSPropertyListSerialization dataWithPropertyList:gestalt
                                                                format:NSPropertyListBinaryFormat_v1_0
                                                               options:0
                                                                 error:&error];
    if (!data) {
        fprintf(stderr, "serialize failed: %s\n", error.localizedDescription.UTF8String);
        return NO;
    }
    NSString *tmpPath = [kGestaltPath stringByAppendingString:@".irftmp"];
    if (![data writeToFile:tmpPath atomically:NO]) {
        fprintf(stderr, "write failed: %s\n", tmpPath.UTF8String);
        return NO;
    }
    if (haveStat) {
        chown(tmpPath.fileSystemRepresentation, st.st_uid, st.st_gid);
        chmod(tmpPath.fileSystemRepresentation, st.st_mode & 07777);
    }
    if (rename(tmpPath.fileSystemRepresentation, kGestaltPath.fileSystemRepresentation) != 0) {
        fprintf(stderr, "rename failed\n");
        unlink(tmpPath.fileSystemRepresentation);
        return NO;
    }
    return YES;
}

static BOOL SetSubtype(NSInteger value) {
    NSMutableDictionary *gestalt = LoadGestalt();
    NSMutableDictionary *traits = ArtworkTraits(gestalt);
    if (!traits) {
        fprintf(stderr, "ArtworkTraits not found in MobileGestalt plist\n");
        return NO;
    }
    traits[@"ArtworkDeviceSubType"] = @(value);
    return WriteGestalt(gestalt);
}

static void BackupOriginalIfNeeded(void) {
    if ([[NSFileManager defaultManager] fileExistsAtPath:kBackupPath]) {
        return;
    }
    NSNumber *current = CurrentSubtype();
    if (!current) {
        return;
    }
    NSString *dir = kBackupPath.stringByDeletingLastPathComponent;
    [[NSFileManager defaultManager] createDirectoryAtPath:dir
                              withIntermediateDirectories:YES
                                               attributes:nil
                                                    error:NULL];
    [[NSString stringWithFormat:@"%ld\n", (long)current.integerValue]
        writeToFile:kBackupPath atomically:YES encoding:NSUTF8StringEncoding error:NULL];
    chown(dir.fileSystemRepresentation, 501, 501);
    chown(kBackupPath.fileSystemRepresentation, 501, 501);
}

int main(int argc, char *argv[]) {
    @autoreleasepool {
        if (argc < 2) {
            fprintf(stderr, "usage: ligestalt get|set <value>|restore\n");
            return 2;
        }
        NSString *command = @(argv[1]);
        if ([command isEqualToString:@"get"]) {
            NSNumber *current = CurrentSubtype();
            if (!current) {
                fprintf(stderr, "could not read ArtworkDeviceSubType\n");
                return 1;
            }
            printf("%ld\n", (long)current.integerValue);
            return 0;
        }
        if ([command isEqualToString:@"set"] && argc >= 3) {
            NSInteger value = @(argv[2]).integerValue;
            if (value <= 0) {
                fprintf(stderr, "invalid subtype: %s\n", argv[2]);
                return 2;
            }
            BackupOriginalIfNeeded();
            return SetSubtype(value) ? 0 : 1;
        }
        if ([command isEqualToString:@"restore"]) {
            NSString *saved = [NSString stringWithContentsOfFile:kBackupPath
                                                          encoding:NSUTF8StringEncoding
                                                             error:NULL];
            if (!saved) {
                // Backup made by IslandRadiusFix8 before the rename.
                saved = [NSString stringWithContentsOfFile:
                    @"/var/mobile/Library/IslandRadiusFix8/original-subtype"
                                                  encoding:NSUTF8StringEncoding
                                                     error:NULL];
            }
            NSInteger value = saved.integerValue;
            if (value <= 0) {
                fprintf(stderr, "no backed-up original subtype\n");
                return 1;
            }
            return SetSubtype(value) ? 0 : 1;
        }
        fprintf(stderr, "usage: ligestalt get|set <value>|restore\n");
        return 2;
    }
}
