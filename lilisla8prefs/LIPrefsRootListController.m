#import "LIPrefsRootListController.h"
#import <Preferences/PSSpecifier.h>
#include <spawn.h>
#include <sys/wait.h>

static NSString *const LIPrefsDomain = @"com.satoshiinu.lilisla8";

@implementation LIPrefsRootListController

- (NSArray *)specifiers {
    if (!_specifiers) {
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
        [self refreshGestaltStatus];
    }
    return _specifiers;
}

- (NSString *)helperPath {
    for (NSString *path in @[ @"/var/jb/usr/bin/ligestalt", @"/usr/bin/ligestalt" ]) {
        if ([[NSFileManager defaultManager] fileExistsAtPath:path]) {
            return path;
        }
    }
    return nil;
}

// Runs ligestalt with the given arguments, returns its stdout on
// success and nil on failure.
- (NSString *)runHelper:(NSArray<NSString *> *)arguments {
    NSString *helper = [self helperPath];
    if (!helper) {
        return nil;
    }
    int pipefd[2];
    if (pipe(pipefd) != 0) {
        return nil;
    }
    posix_spawn_file_actions_t actions;
    posix_spawn_file_actions_init(&actions);
    posix_spawn_file_actions_adddup2(&actions, pipefd[1], STDOUT_FILENO);
    posix_spawn_file_actions_addclose(&actions, pipefd[0]);
    posix_spawn_file_actions_addclose(&actions, pipefd[1]);

    NSMutableArray<NSString *> *all = [NSMutableArray arrayWithObject:helper];
    [all addObjectsFromArray:arguments];
    char **argv = calloc(all.count + 1, sizeof(char *));
    for (NSUInteger i = 0; i < all.count; i++) {
        argv[i] = (char *)all[i].UTF8String;
    }
    extern char **environ;
    pid_t pid;
    int spawnResult = posix_spawn(&pid, helper.UTF8String, &actions, NULL, argv, environ);
    free(argv);
    posix_spawn_file_actions_destroy(&actions);
    close(pipefd[1]);
    if (spawnResult != 0) {
        close(pipefd[0]);
        return nil;
    }
    NSMutableData *data = [NSMutableData data];
    char buffer[256];
    ssize_t count;
    while ((count = read(pipefd[0], buffer, sizeof(buffer))) > 0) {
        [data appendBytes:buffer length:count];
    }
    close(pipefd[0]);
    int status = 0;
    waitpid(pid, &status, 0);
    if (!WIFEXITED(status) || WEXITSTATUS(status) != 0) {
        return nil;
    }
    return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
}

- (void)refreshGestaltStatus {
    NSString *current = [[self runHelper:@[ @"get" ]]
        stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    for (PSSpecifier *specifier in _specifiers) {
        if ([specifier.identifier isEqualToString:@"gestaltCurrent"]) {
            specifier.name = current.length > 0
                ? [NSString stringWithFormat:@"Current Subtype: %@", current]
                : @"Current Subtype: unknown";
        }
    }
}

- (void)showAlert:(NSString *)title message:(NSString *)message {
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:title
                                            message:message
                                     preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK"
                                                  style:UIAlertActionStyleDefault
                                                handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)applyGestaltSubtype {
    CFPropertyListRef value = CFPreferencesCopyAppValue(
        CFSTR("gestaltSubtype"), (__bridge CFStringRef)LIPrefsDomain);
    NSInteger subtype = [CFBridgingRelease(value) integerValue];
    if (subtype <= 0) {
        subtype = 2556;
    }
    NSString *result = [self runHelper:@[ @"set", [NSString stringWithFormat:@"%ld", (long)subtype] ]];
    if (!result) {
        [self showAlert:@"Failed"
                message:@"Could not write the MobileGestalt plist. "
                         "Nothing was changed."];
        return;
    }
    [self refreshGestaltStatus];
    [self reloadSpecifiers];
    [self respring];
}

- (void)restoreGestaltSubtype {
    NSString *result = [self runHelper:@[ @"restore" ]];
    if (!result) {
        [self showAlert:@"Nothing to Restore"
                message:@"No original subtype has been backed up yet. "
                         "The backup is made the first time you apply a subtype."];
        return;
    }
    [self refreshGestaltStatus];
    [self reloadSpecifiers];
    [self respring];
}

- (void)openGitHub {
    [[UIApplication sharedApplication]
        openURL:[NSURL URLWithString:@"https://github.com/satoshiinu2/LilIsla8"]
        options:@{}
        completionHandler:nil];
}

- (void)respring {
    const char *candidates[] = {
        "/var/jb/usr/bin/sbreload",
        "/usr/bin/sbreload",
        NULL
    };
    for (int i = 0; candidates[i] != NULL; i++) {
        if (![[NSFileManager defaultManager] fileExistsAtPath:@(candidates[i])]) {
            continue;
        }
        pid_t pid;
        char *argv[] = { (char *)candidates[i], NULL };
        extern char **environ;
        if (posix_spawn(&pid, candidates[i], NULL, NULL, argv, environ) == 0) {
            return;
        }
    }
}

@end
