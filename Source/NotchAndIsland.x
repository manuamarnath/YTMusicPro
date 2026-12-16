#import <UIKit/UIKit.h>
#import "Utils/YTMProAccent.h"
#import "Headers/YTPlayerViewController.h"

static BOOL YTMUN(NSString *key) {
    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    return [dict[key] boolValue];
}

static NSString *gNotchTrackText = @"YTMusicPro";

@interface YTMProNotchOverlay : UIView
@property (nonatomic, strong) CAGradientLayer *glowLayer;
@property (nonatomic, strong) UILabel *marqueeLabel;
@property (nonatomic, strong) UIView *miniEqView;
+ (instancetype)shared;
- (void)attachToWindow:(UIWindow *)window;
- (void)refreshAppearance;
@end

@implementation YTMProNotchOverlay
+ (instancetype)shared {
    static YTMProNotchOverlay *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [[YTMProNotchOverlay alloc] initWithFrame:CGRectZero];
        inst.userInteractionEnabled = NO;
        inst.backgroundColor = [UIColor clearColor];
    });
    return inst;
}

- (void)attachToWindow:(UIWindow *)window {
    if (!window) return;
    if (self.superview != window) {
        self.frame = CGRectMake(0, 0, window.bounds.size.width, 72.0);
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        [window addSubview:self];
    }
    [window bringSubviewToFront:self];
    [self refreshAppearance];
}

- (void)refreshAppearance {
    BOOL master = YTMUN(@"YTMUltimateIsEnabled");
    BOOL glowOn = master && YTMUN(@"notchGlow");
    BOOL tickerOn = master && YTMUN(@"notchTicker");
    UIColor *accent = YTMProAccentColor();

    self.hidden = !(glowOn || tickerOn);
    if (self.hidden) return;

    // 1. Notch / Dynamic Island Glow
    if (!self.glowLayer) {
        self.glowLayer = [CAGradientLayer layer];
        self.glowLayer.locations = @[@0.0, @0.55, @1.0];
        [self.layer insertSublayer:self.glowLayer atIndex:0];
    }
    self.glowLayer.hidden = !glowOn;
    if (glowOn) {
        self.glowLayer.frame = CGRectMake(0, 0, self.bounds.size.width, 64.0);
        self.glowLayer.colors = @[
            (id)[accent colorWithAlphaComponent:0.42].CGColor,
            (id)[accent colorWithAlphaComponent:0.12].CGColor,
            (id)[UIColor clearColor].CGColor
        ];
        if (![self.glowLayer animationForKey:@"notchPulse"]) {
            CABasicAnimation *pulse = [CABasicAnimation animationWithKeyPath:@"opacity"];
            pulse.fromValue = @(0.55);
            pulse.toValue = @(1.0);
            pulse.duration = 2.0;
            pulse.autoreverses = YES;
            pulse.repeatCount = HUGE_VALF;
            [self.glowLayer addAnimation:pulse forKey:@"notchPulse"];
        }
    }

    // 2. Mini-EQ & Track Marquee beside/below Notch
    if (!self.miniEqView) {
        self.miniEqView = [[UIView alloc] initWithFrame:CGRectMake(14, 46, 20, 12)];
        for (NSInteger i = 0; i < 4; i++) {
            CALayer *bar = [CALayer layer];
            bar.cornerRadius = 1.0;
            bar.frame = CGRectMake(i * 5, 8, 3, 4);
            [self.miniEqView.layer addSublayer:bar];
        }
        [self addSubview:self.miniEqView];
    }
    if (!self.marqueeLabel) {
        self.marqueeLabel = [[UILabel alloc] initWithFrame:CGRectMake(38, 43, self.bounds.size.width - 52, 16)];
        self.marqueeLabel.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightSemibold];
        self.marqueeLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        [self addSubview:self.marqueeLabel];
    }

    self.miniEqView.hidden = !tickerOn;
    self.marqueeLabel.hidden = !tickerOn;
    if (tickerOn) {
        self.marqueeLabel.frame = CGRectMake(38, 43, self.bounds.size.width - 52, 16);
        self.marqueeLabel.text = gNotchTrackText;
        self.marqueeLabel.textColor = [accent colorWithAlphaComponent:0.92];
        NSArray<CALayer *> *bars = self.miniEqView.layer.sublayers;
        for (NSInteger i = 0; i < bars.count; i++) {
            bars[i].backgroundColor = accent.CGColor;
            if (![bars[i] animationForKey:@"miniEq"]) {
                CABasicAnimation *a = [CABasicAnimation animationWithKeyPath:@"bounds.size.height"];
                a.fromValue = @(3.0);
                a.toValue = @(11.0);
                a.duration = 0.4 + i * 0.11;
                a.autoreverses = YES;
                a.repeatCount = HUGE_VALF;
                [bars[i] addAnimation:a forKey:@"miniEq"];
            }
        }
    }
}
@end

%hook UIWindow
- (void)makeKeyAndVisible {
    %orig;
    [[YTMProNotchOverlay shared] attachToWindow:self];
}
%end

%hook YTPlayerViewController
- (void)playbackController:(id)arg1 didActivateVideo:(id)arg2 withPlaybackData:(id)arg3 {
    %orig;
    @try {
        id playerResponse = [arg3 valueForKey:@"playerResponse"];
        id videoDetails = [playerResponse valueForKey:@"videoDetails"];
        NSString *title = [videoDetails valueForKey:@"title"];
        NSString *author = [videoDetails valueForKey:@"author"];
        if (title.length) {
            gNotchTrackText = author.length ? [NSString stringWithFormat:@"%@ — %@", title, author] : title;
            dispatch_async(dispatch_get_main_queue(), ^{
                [[YTMProNotchOverlay shared] refreshAppearance];
            });
        }
    } @catch (NSException *ignored) {}
}
%end

#pragma mark - Hide Home Indicator
%hook YTMWatchViewController
- (BOOL)prefersHomeIndicatorAutoHidden {
    return (YTMUN(@"YTMUltimateIsEnabled") && YTMUN(@"hideHomeIndicator")) ? YES : %orig;
}
%end

%hook YTMNowPlayingViewController
- (BOOL)prefersHomeIndicatorAutoHidden {
    return (YTMUN(@"YTMUltimateIsEnabled") && YTMUN(@"hideHomeIndicator")) ? YES : %orig;
}
%end

%ctor {
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"]];
    if (dict[@"notchGlow"] == nil) [dict setObject:@(0) forKey:@"notchGlow"];
    if (dict[@"notchTicker"] == nil) [dict setObject:@(0) forKey:@"notchTicker"];
    if (dict[@"hideHomeIndicator"] == nil) [dict setObject:@(0) forKey:@"hideHomeIndicator"];
    [[NSUserDefaults standardUserDefaults] setObject:dict forKey:@"YTMUltimate"];
}
