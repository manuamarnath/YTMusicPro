#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import "Headers/YTPlayerViewController.h"

static BOOL YTMUEQ(NSString *key) {
    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    return [dict[key] boolValue];
}

static NSInteger YTMUEQInt(NSString *key, NSInteger fallback) {
    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    return dict[key] ? [dict[key] integerValue] : fallback;
}

#pragma mark - 5-Band EQ Controller (AVAudioUnitEQ)
@interface YTMProEQEngine : NSObject
@property (nonatomic, strong) AVAudioUnitEQ *eqUnit;
+ (instancetype)shared;
- (void)applyStoredBands;
@end

@implementation YTMProEQEngine
+ (instancetype)shared {
    static YTMProEQEngine *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [[YTMProEQEngine alloc] init];
        inst.eqUnit = [[AVAudioUnitEQ alloc] initWithNumberOfBands:5];
        NSArray<NSNumber *> *freqs = @[@60.0f, @230.0f, @910.0f, @3600.0f, @14000.0f];
        for (NSInteger i = 0; i < 5; i++) {
            AVAudioUnitEQFilterParameters *band = inst.eqUnit.bands[i];
            band.filterType = AVAudioUnitEQFilterTypeParametric;
            band.frequency = [freqs[i] floatValue];
            band.bandwidth = 1.0f;
            band.bypass = NO;
        }
        [inst applyStoredBands];
        [[NSNotificationCenter defaultCenter] addObserver:inst selector:@selector(applyStoredBands) name:@"YTMProEQUpdated" object:nil];
    });
    return inst;
}

- (void)applyStoredBands {
    BOOL enabled = YTMUEQ(@"YTMUltimateIsEnabled") && YTMUEQ(@"eqEnabled");
    self.eqUnit.bypass = !enabled;
    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    NSArray *bands = dict[@"eqBands"] ?: @[@0, @0, @0, @0, @0];
    for (NSInteger i = 0; i < 5 && i < bands.count; i++) {
        self.eqUnit.bands[i].gain = [bands[i] floatValue];
    }
}
@end

#pragma mark - Crossfade Between Tracks
@interface YTPlayerViewController (YTMProCrossfade)
- (void)ytmpro_applyCrossfadeForCurrentTime:(double)current total:(double)total;
@end

%hook YTPlayerViewController
- (void)playbackController:(id)arg1 didActivateVideo:(id)arg2 withPlaybackData:(id)arg3 {
    %orig;
    [YTMProEQEngine shared];

    if (!YTMUEQ(@"YTMUltimateIsEnabled") || !YTMUEQ(@"crossfadeEnabled")) return;

    // Fade in smoothly on new track start
    if ([self respondsToSelector:@selector(setVolume:)]) {
        @try {
            [self setValue:@(0.15f) forKey:@"volume"];
            [NSTimer scheduledTimerWithTimeInterval:0.08 repeats:YES block:^(NSTimer *t) {
                static float vol = 0.15f;
                vol = MIN(1.0f, vol + 0.12f);
                @try { [self setValue:@(vol) forKey:@"volume"]; } @catch (NSException *ignored) {}
                if (vol >= 1.0f) {
                    vol = 0.15f;
                    [t invalidate];
                }
            }];
        } @catch (NSException *ignored) {}
    }
}

- (void)singleVideo:(id)video currentVideoTimeDidChange:(id)time {
    %orig;
    if (!YTMUEQ(@"YTMUltimateIsEnabled") || !YTMUEQ(@"crossfadeEnabled")) return;

    double fadeSecs = (double)YTMUEQInt(@"crossfadeDuration", 4);
    if (fadeSecs <= 0) return;

    double total = 0.0;
    @try {
        NSNumber *tot = [video valueForKey:@"totalTime"];
        if (tot) total = [tot doubleValue];
    } @catch (NSException *ignored) {}

    if (total > fadeSecs + 2.0) {
        double remaining = total - self.currentVideoMediaTime;
        if (remaining > 0 && remaining <= fadeSecs) {
            float factor = MAX(0.1f, (float)(remaining / fadeSecs));
            @try { [self setValue:@(factor) forKey:@"volume"]; } @catch (NSException *ignored) {}
        }
    }
}
%end

%ctor {
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"]];
    if (dict[@"eqEnabled"] == nil) [dict setObject:@(0) forKey:@"eqEnabled"];
    if (dict[@"eqPreset"] == nil) [dict setObject:@(0) forKey:@"eqPreset"];
    if (dict[@"eqBands"] == nil) [dict setObject:@[@0, @0, @0, @0, @0] forKey:@"eqBands"];
    if (dict[@"crossfadeEnabled"] == nil) [dict setObject:@(0) forKey:@"crossfadeEnabled"];
    if (dict[@"crossfadeDuration"] == nil) [dict setObject:@(4) forKey:@"crossfadeDuration"];
    [[NSUserDefaults standardUserDefaults] setObject:dict forKey:@"YTMUltimate"];
}
