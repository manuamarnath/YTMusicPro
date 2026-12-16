#import <UIKit/UIKit.h>
#import "Utils/NSBundle+YTMU.h"
#import "Utils/YTMProAccent.h"
#import "Headers/YTMNowPlayingView.h"
#import "Headers/YTMPlayerControlsView.h"

static BOOL YTMUTheme(NSString *key) {
    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    return [dict[key] boolValue];
}

static NSInteger YTMUActiveThemeMode(void) {
    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    return dict[@"themeMode"] ? [dict[@"themeMode"] integerValue] : 0;
}

static BOOL isCustomPlayerThemeEnabled(void) {
    NSInteger mode = YTMUActiveThemeMode();
    return YTMUTheme(@"YTMUltimateIsEnabled") && (YTMUTheme(@"customPlayerTheme") || mode == 0 || mode == 1);
}

static UIImage *YTMProBackgroundTexture(void) {
    NSString *path = [NSBundle.ytmu_defaultBundle pathForResource:@"bg_texture" ofType:@"jpg"];
    return path ? [UIImage imageWithContentsOfFile:path] : nil;
}

%hook YTMNowPlayingView
- (void)layoutSubviews {
    %orig;
    NSInteger bgTag = 9091;
    UIImageView *bgView = [self viewWithTag:bgTag];
    UIView *eqStrip = [self viewWithTag:9092];

    if (!isCustomPlayerThemeEnabled()) {
        if (bgView) bgView.hidden = YES;
        if (eqStrip) eqStrip.hidden = YES;
        return;
    }

    if (!bgView) {
        UIImage *texture = YTMProBackgroundTexture();
        if (texture) {
            bgView = [[UIImageView alloc] initWithImage:texture];
            bgView.tag = bgTag;
            bgView.contentMode = UIViewContentModeScaleAspectFill;
            bgView.clipsToBounds = YES;
            bgView.userInteractionEnabled = NO;
            bgView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            [self insertSubview:bgView atIndex:0];
        }
    }
    if (bgView) {
        bgView.hidden = NO;
        bgView.alpha = (YTMUActiveThemeMode() == 1) ? 0.22 : 0.35;
        bgView.frame = self.bounds;
    }

    NSInteger eqTag = 9092;
    if (!eqStrip) {
        eqStrip = [[UIView alloc] initWithFrame:CGRectZero];
        eqStrip.tag = eqTag;
        eqStrip.userInteractionEnabled = NO;

        NSInteger barCount = 24;
        for (NSInteger i = 0; i < barCount; i++) {
            CALayer *bar = [CALayer layer];
            bar.backgroundColor = [YTMProAccentColor() colorWithAlphaComponent:0.85].CGColor;
            bar.cornerRadius = 1.5;
            [eqStrip.layer addSublayer:bar];
        }
        [self addSubview:eqStrip];
    }

    BOOL eqActive = YTMUTheme(@"audioReactiveEq");
    if (eqStrip) {
        eqStrip.hidden = !eqActive;
        if (eqActive) {
            CGFloat stripW = MIN(self.bounds.size.width - 56.0, 320.0);
            CGFloat stripH = 12.0;
            CGFloat yPos = self.playerControlsView ? MAX(20.0, self.playerControlsView.frame.origin.y - 14.0) : (self.bounds.size.height * 0.72);
            eqStrip.frame = CGRectMake((self.bounds.size.width - stripW) / 2.0, yPos, stripW, stripH);

            UIColor *accent = [YTMProAccentColor() colorWithAlphaComponent:0.85];
            NSArray<CALayer *> *bars = eqStrip.layer.sublayers;
            NSInteger count = bars.count;
            if (count > 0) {
                CGFloat gap = 3.0;
                CGFloat barW = (stripW - gap * (count - 1)) / count;
                for (NSInteger i = 0; i < count; i++) {
                    CALayer *bar = bars[i];
                    bar.backgroundColor = accent.CGColor;
                    bar.frame = CGRectMake(i * (barW + gap), stripH - 4.0, barW, 4.0);
                    if (![bar animationForKey:@"ytmProEq"]) {
                        CABasicAnimation *anim = [CABasicAnimation animationWithKeyPath:@"bounds.size.height"];
                        anim.fromValue = @(3.0);
                        anim.toValue = @(6.0 + (i % 4) * 2.5);
                        anim.duration = 0.45 + (i % 5) * 0.12;
                        anim.autoreverses = YES;
                        anim.repeatCount = HUGE_VALF;
                        anim.beginTime = CACurrentMediaTime() + (i % 6) * 0.08;
                        [bar addAnimation:anim forKey:@"ytmProEq"];
                    }
                }
            }
        }
    }
}
%end

%ctor {
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"]];
    if (dict[@"themeMode"] == nil) {
        [dict setObject:@(0) forKey:@"themeMode"];
    }
    if (dict[@"customPlayerTheme"] == nil) {
        [dict setObject:@(1) forKey:@"customPlayerTheme"];
    }
    [[NSUserDefaults standardUserDefaults] setObject:dict forKey:@"YTMUltimate"];
}
