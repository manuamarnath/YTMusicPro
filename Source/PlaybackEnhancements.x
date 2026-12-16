#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import "Headers/YTPlayerViewController.h"
#import "Headers/YTMToastController.h"

static BOOL YTMUE(NSString *key) {
    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    return [dict[key] boolValue];
}

#pragma mark - Sleep Timer Manager
@interface YTMProSleepTimer : NSObject
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, assign) NSTimeInterval remainingSeconds;
@property (nonatomic, weak) id activePlayerVC;
+ (instancetype)shared;
- (void)scheduleMinutes:(NSInteger)minutes;
- (void)cancel;
@end

@implementation YTMProSleepTimer
+ (instancetype)shared {
    static YTMProSleepTimer *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ inst = [[YTMProSleepTimer alloc] init]; });
    return inst;
}

- (void)scheduleMinutes:(NSInteger)minutes {
    [self.timer invalidate];
    self.timer = nil;

    if (minutes <= 0) {
        [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:@"YTMProSleepTimerMinutes"];
        return;
    }

    [[NSUserDefaults standardUserDefaults] setInteger:minutes forKey:@"YTMProSleepTimerMinutes"];
    self.remainingSeconds = minutes * 60.0;

    self.timer = [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:YES block:^(NSTimer *t) {
        self.remainingSeconds -= 1.0;

        // Smooth fade-out during the final 10 seconds
        if (self.remainingSeconds <= 10.0 && self.remainingSeconds > 0) {
            float factor = (float)(self.remainingSeconds / 10.0);
            if ([self.activePlayerVC respondsToSelector:@selector(setVolume:)]) {
                @try { [self.activePlayerVC setValue:@(factor) forKey:@"volume"]; } @catch (NSException *ignored) {}
            }
        }

        if (self.remainingSeconds <= 0) {
            [t invalidate];
            self.timer = nil;
            [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:@"YTMProSleepTimerMinutes"];
            if ([self.activePlayerVC respondsToSelector:@selector(pause)]) {
                [self.activePlayerVC performSelector:@selector(pause)];
            }
        }
    }];
}

- (void)cancel {
    [self scheduleMinutes:0];
}
@end

#pragma mark - Picture-in-Picture (PiP)
%hook YTMPlayerConfig
- (BOOL)isPictureInPictureEnabled {
    return (YTMUE(@"YTMUltimateIsEnabled") && YTMUE(@"enablePiP")) ? YES : %orig;
}
- (void)setPictureInPictureEnabled:(BOOL)enabled {
    (YTMUE(@"YTMUltimateIsEnabled") && YTMUE(@"enablePiP")) ? %orig(YES) : %orig;
}
%end

%hook YTPlayerStatus
- (id)initWithExternalPlayback:(_Bool)arg1 backgroundPlayback:(_Bool)arg2 inlinePlaybackActive:(_Bool)arg3 cardboardModeActive:(_Bool)arg4 layout:(int)arg5 userAudioOnlyModeActive:(_Bool)arg6 blackoutActive:(_Bool)arg7 clipID:(id)arg8 accountLinkState:(id)arg9 muted:(_Bool)arg10 pictureInPicture:(_Bool)arg11 {
    if (YTMUE(@"YTMUltimateIsEnabled") && YTMUE(@"enablePiP")) {
        arg11 = YES;
    }
    return %orig(arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9, arg10, arg11);
}
%end

#pragma mark - Disable Loudness Normalization
%hook YTIAudioConfig
- (float)loudnessDb {
    return (YTMUE(@"YTMUltimateIsEnabled") && YTMUE(@"disableLoudnessNorm")) ? 0.0f : %orig;
}
- (float)perceptualLoudnessDb {
    return (YTMUE(@"YTMUltimateIsEnabled") && YTMUE(@"disableLoudnessNorm")) ? 0.0f : %orig;
}
%end

#pragma mark - Persistent Shuffle & Repeat + Auto-Skip Disliked
%hook YTQueueController
- (void)setShuffleEnabled:(BOOL)enabled {
    %orig;
    if (YTMUE(@"YTMUltimateIsEnabled") && YTMUE(@"persistShuffleRepeat")) {
        [[NSUserDefaults standardUserDefaults] setBool:enabled forKey:@"YTMProSavedShuffle"];
    }
}

- (void)setRepeatMode:(NSInteger)mode {
    %orig;
    if (YTMUE(@"YTMUltimateIsEnabled") && YTMUE(@"persistShuffleRepeat")) {
        [[NSUserDefaults standardUserDefaults] setInteger:mode forKey:@"YTMProSavedRepeat"];
    }
}
%end

%hook YTPlayerViewController
- (void)playbackController:(id)arg1 didActivateVideo:(id)arg2 withPlaybackData:(id)arg3 {
    %orig;
    [YTMProSleepTimer shared].activePlayerVC = self;

    if (!YTMUE(@"YTMUltimateIsEnabled")) return;

    // Auto-skip disliked tracks
    if (YTMUE(@"autoSkipDisliked")) {
        @try {
            id playerResponse = [arg3 valueForKey:@"playerResponse"];
            id videoDetails = [playerResponse valueForKey:@"videoDetails"];
            NSNumber *likeStatus = [videoDetails valueForKey:@"likeStatus"];
            if (likeStatus && [likeStatus integerValue] == 2) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    if ([self respondsToSelector:@selector(didTapNextButton)]) {
                        [self performSelector:@selector(didTapNextButton)];
                    }
                });
            }
        } @catch (NSException *ignored) {}
    }
}
%end

%ctor {
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"]];
    if (dict[@"enablePiP"] == nil) [dict setObject:@(1) forKey:@"enablePiP"];
    if (dict[@"disableLoudnessNorm"] == nil) [dict setObject:@(0) forKey:@"disableLoudnessNorm"];
    if (dict[@"persistShuffleRepeat"] == nil) [dict setObject:@(1) forKey:@"persistShuffleRepeat"];
    if (dict[@"autoSkipDisliked"] == nil) [dict setObject:@(0) forKey:@"autoSkipDisliked"];
    [[NSUserDefaults standardUserDefaults] setObject:dict forKey:@"YTMUltimate"];

    [[NSNotificationCenter defaultCenter] addObserverForName:@"YTMProSetSleepTimer" object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *note) {
        NSInteger mins = [note.userInfo[@"minutes"] integerValue];
        [[YTMProSleepTimer shared] scheduleMinutes:mins];
    }];
}
