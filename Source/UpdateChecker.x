#import "UpdateChecker.h"

static NSString *const kYTMProReleasesAPI = @"https://api.github.com/repos/manuamarnath/YTMusicPro/releases/latest";
static NSString *const kYTMProReleasesPage = @"https://github.com/manuamarnath/YTMusicPro/releases";

@implementation YTMProUpdateChecker

+ (NSString *)currentVersion {
    return @(OS_STRINGIFY(TWEAK_VERSION));
}

+ (NSString *)cleanVersion:(NSString *)version {
    if (!version) return @"0.0.0";
    NSString *trimmed = [version stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([trimmed hasPrefix:@"v"] || [trimmed hasPrefix:@"V"]) {
        trimmed = [trimmed substringFromIndex:1];
    }
    return trimmed;
}

+ (BOOL)isVersion:(NSString *)remoteVersion newerThan:(NSString *)localVersion {
    NSString *cleanRemote = [self cleanVersion:remoteVersion];
    NSString *cleanLocal = [self cleanVersion:localVersion];
    return [cleanRemote compare:cleanLocal options:NSNumericSearch] == NSOrderedDescending;
}

+ (UIViewController *)topMostViewController {
    UIWindow *keyWindow = nil;
    for (UIWindowScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (scene.activationState == UISceneActivationStateForegroundActive && [scene isKindOfClass:[UIWindowScene class]]) {
            for (UIWindow *win in scene.windows) {
                if (win.isKeyWindow) {
                    keyWindow = win;
                    break;
                }
            }
        }
        if (keyWindow) break;
    }
    UIViewController *top = keyWindow.rootViewController;
    while (top.presentedViewController) {
        top = top.presentedViewController;
    }
    return top;
}

+ (void)fetchLatestReleaseWithCompletion:(void (^)(NSDictionary *releaseInfo, NSError *error))completion {
    NSURL *url = [NSURL URLWithString:kYTMProReleasesAPI];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    [request setValue:@"application/vnd.github+json" forHTTPHeaderField:@"Accept"];
    [request setValue:@"YTMusicPro-iOS" forHTTPHeaderField:@"User-Agent"];
    request.timeoutInterval = 10.0;

    [[[NSURLSession sharedSession] dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error || !data) {
            dispatch_async(dispatch_get_main_queue(), ^{
                if (completion) completion(nil, error);
            });
            return;
        }
        NSError *jsonError = nil;
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (jsonError || ![json isKindOfClass:[NSDictionary class]] || !json[@"tag_name"]) {
                if (completion) completion(nil, jsonError);
            } else {
                if (completion) completion(json, nil);
            }
        });
    }] resume];
}

+ (void)presentUpdateAlertForRelease:(NSDictionary *)releaseInfo fromViewController:(UIViewController *)presenter {
    if (!presenter) return;

    NSString *latestTag = releaseInfo[@"tag_name"] ?: @"";
    NSString *notes = releaseInfo[@"body"];
    NSString *releaseURLString = releaseInfo[@"html_url"] ?: kYTMProReleasesPage;

    for (NSDictionary *asset in releaseInfo[@"assets"]) {
        if ([asset[@"name"] hasSuffix:@".ipa"] && asset[@"browser_download_url"]) {
            releaseURLString = asset[@"browser_download_url"];
            break;
        }
    }

    NSString *cleanNotes = ([notes isKindOfClass:[NSString class]] && notes.length > 0)
        ? (notes.length > 500 ? [[notes substringToIndex:500] stringByAppendingString:@"..."] : notes)
        : @"Bug fixes and performance improvements.";

    NSString *message = [NSString stringWithFormat:@"New version: %@ (Current: v%@)\n\nChangelog:\n%@",
                         latestTag, [self currentVersion], cleanNotes];

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"YTMusicPro Update Available"
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];

    [alert addAction:[UIAlertAction actionWithTitle:@"Update Now" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSURL *target = [NSURL URLWithString:releaseURLString];
        if (target && [[UIApplication sharedApplication] canOpenURL:target]) {
            [[UIApplication sharedApplication] openURL:target options:@{} completionHandler:nil];
        }
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:@"Remind Me Later" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [[NSUserDefaults standardUserDefaults] setDouble:[[NSDate date] timeIntervalSince1970] forKey:@"YTMProLastUpdateCheck"];
    }]];

    [alert addAction:[UIAlertAction actionWithTitle:@"Skip This Version" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
        [[NSUserDefaults standardUserDefaults] setObject:latestTag forKey:@"YTMProSkippedVersion"];
    }]];

    [presenter presentViewController:alert animated:YES completion:nil];
}

+ (void)checkForUpdatesOnLaunch {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSDictionary *dict = [defaults dictionaryForKey:@"YTMUltimate"];
    if (dict[@"autoCheckUpdates"] && ![dict[@"autoCheckUpdates"] boolValue]) return;

    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    NSTimeInterval lastCheck = [defaults doubleForKey:@"YTMProLastUpdateCheck"];
    if (now - lastCheck < 43200) return; // Check at most once every 12 hours

    [defaults setDouble:now forKey:@"YTMProLastUpdateCheck"];

    [self fetchLatestReleaseWithCompletion:^(NSDictionary *releaseInfo, NSError *error) {
        if (!releaseInfo || error) return;
        NSString *tag = releaseInfo[@"tag_name"];
        NSString *skipped = [defaults stringForKey:@"YTMProSkippedVersion"];
        if (skipped && [skipped isEqualToString:tag]) return;

        if ([self isVersion:tag newerThan:[self currentVersion]]) {
            UIViewController *top = [self topMostViewController];
            [self presentUpdateAlertForRelease:releaseInfo fromViewController:top];
        }
    }];
}

+ (void)checkForUpdatesManuallyFromViewController:(UIViewController *)viewController {
    [self fetchLatestReleaseWithCompletion:^(NSDictionary *releaseInfo, NSError *error) {
        if (!viewController) return;
        if (error || !releaseInfo) {
            UIAlertController *errAlert = [UIAlertController alertControllerWithTitle:@"YTMusicPro"
                                                                              message:@"No published releases found yet or unable to reach GitHub."
                                                                       preferredStyle:UIAlertControllerStyleAlert];
            [errAlert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
            [viewController presentViewController:errAlert animated:YES completion:nil];
            return;
        }

        if ([self isVersion:releaseInfo[@"tag_name"] newerThan:[self currentVersion]]) {
            [self presentUpdateAlertForRelease:releaseInfo fromViewController:viewController];
        } else {
            NSString *msg = [NSString stringWithFormat:@"You are on the latest version (v%@).", [self currentVersion]];
            UIAlertController *okAlert = [UIAlertController alertControllerWithTitle:@"Up to Date"
                                                                             message:msg
                                                                      preferredStyle:UIAlertControllerStyleAlert];
            [okAlert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
            [viewController presentViewController:okAlert animated:YES completion:nil];
        }
    }];
}

@end

%ctor {
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"]];
    if (dict[@"autoCheckUpdates"] == nil) {
        [dict setObject:@(1) forKey:@"autoCheckUpdates"];
        [[NSUserDefaults standardUserDefaults] setObject:dict forKey:@"YTMUltimate"];
    }

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [YTMProUpdateChecker checkForUpdatesOnLaunch];
    });
}
