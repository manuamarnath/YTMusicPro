#import <UIKit/UIKit.h>
#import "Utils/NSBundle+YTMU.h"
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

    if (!isCustomPlayerThemeEnabled()) {
        if (bgView) bgView.hidden = YES;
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

    NSArray *optionalBindings = @[
        @[@"playPauseButton", @"pause"],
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
