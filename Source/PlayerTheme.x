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

static UIImage *YTMProPlayerIcon(NSString *name) {
    NSString *path = [NSBundle.ytmu_defaultBundle pathForResource:name ofType:@"png" inDirectory:@"icons/player"];
    if (!path) return nil;
    UIImage *img = [UIImage imageWithContentsOfFile:path];
    return [img imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

static UIImage *YTMProBackgroundTexture(void) {
    NSString *path = [NSBundle.ytmu_defaultBundle pathForResource:@"bg_texture" ofType:@"jpg"];
    return path ? [UIImage imageWithContentsOfFile:path] : nil;
}

static void YTMProApplyButtonIcon(UIButton *button, NSString *iconName) {
    if (!button || ![button isKindOfClass:[UIButton class]]) return;
    UIImage *icon = YTMProPlayerIcon(iconName);
    if (!icon) return;
    [button setImage:icon forState:UIControlStateNormal];
    [button setImage:icon forState:UIControlStateSelected];
    [button setImage:icon forState:UIControlStateHighlighted];
    button.imageView.contentMode = UIViewContentModeScaleAspectFit;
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

%hook YTMPlayerControlsView
- (void)layoutSubviews {
    %orig;
    if (!isCustomPlayerThemeEnabled()) return;

    if (!YTMUTheme(@"seekButtons")) {
        YTMProApplyButtonIcon(self.prevButton, @"prev");
        YTMProApplyButtonIcon(self.nextButton, @"next");
    }

    UIButton *ppBtn = nil;
    for (NSString *key in @[@"playPauseButton", @"_playPauseButton", @"playButton", @"_playButton"]) {
        @try {
            id candidate = [self valueForKey:key];
            if ([candidate isKindOfClass:[UIButton class]]) {
                ppBtn = (UIButton *)candidate;
                break;
            }
        } @catch (NSException *ignored) {}
    }

    // Fallback: locate the center UIButton between prevButton and nextButton
    if (!ppBtn && self.prevButton && self.nextButton) {
        CGFloat minX = MIN(self.prevButton.center.x, self.nextButton.center.x);
        CGFloat maxX = MAX(self.prevButton.center.x, self.nextButton.center.x);
        for (UIView *sub in self.subviews) {
            if ([sub isKindOfClass:[UIButton class]] && sub != self.prevButton && sub != self.nextButton) {
                if (sub.center.x > minX && sub.center.x < maxX) {
                    ppBtn = (UIButton *)sub;
                    break;
                }
            }
        }
    }

    if (ppBtn) {
        ppBtn.backgroundColor = [UIColor clearColor];
        ppBtn.layer.backgroundColor = [UIColor clearColor].CGColor;
        NSString *a11y = ppBtn.accessibilityLabel.lowercaseString ?: @"";
        BOOL isPlayingState = [a11y containsString:@"pause"] || ppBtn.isSelected;
        UIImage *targetImg = YTMProPlayerIcon(isPlayingState ? @"pause" : @"play");
        if (targetImg) {
            for (UIView *sub in ppBtn.subviews) {
                if (sub.tag != 9095) sub.alpha = 0.0;
            }
            UIImageView *overlay = [ppBtn viewWithTag:9095];
            if (!overlay) {
                overlay = [[UIImageView alloc] initWithFrame:CGRectInset(ppBtn.bounds, 1, 1)];
                overlay.tag = 9095;
                overlay.contentMode = UIViewContentModeScaleAspectFit;
                overlay.userInteractionEnabled = NO;
                overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
                [ppBtn addSubview:overlay];
            }
            overlay.frame = CGRectInset(ppBtn.bounds, 1, 1);
            overlay.image = targetImg;
            [ppBtn bringSubviewToFront:overlay];
        }
    }

    // Locate rightmost Repeat button if KVC key differs
    if (self.nextButton) {
        for (UIView *sub in self.subviews) {
            if ([sub isKindOfClass:[UIButton class]] && sub != self.nextButton && sub.center.x > self.nextButton.center.x + 10.0) {
                YTMProApplyButtonIcon((UIButton *)sub, @"repeat");
                break;
            }
        }
    }

    NSArray *optionalBindings = @[
        @[@"shuffleButton", @"shuffle"],
        @[@"repeatButton", @"repeat"]
    ];

    for (NSArray *pair in optionalBindings) {
        SEL sel = NSSelectorFromString(pair[0]);
        if ([self respondsToSelector:sel]) {
            @try {
                id btn = [self valueForKey:pair[0]];
                YTMProApplyButtonIcon(btn, pair[1]);
            } @catch (NSException *ignored) {}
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
