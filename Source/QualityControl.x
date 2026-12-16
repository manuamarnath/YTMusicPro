#import <UIKit/UIKit.h>
#import "Headers/YTMNowPlayingView.h"
#import "Headers/YTMNowPlayingViewController.h"

static BOOL YTMUQ(NSString *key) {
    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    return [dict[key] boolValue];
}

static NSInteger YTMUQInt(NSString *key, NSInteger fallback) {
    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    return dict[key] ? [dict[key] integerValue] : fallback;
}

static NSArray<NSString *> *YTMProVideoQualityLabels(void) {
    return @[@"Auto", @"360p", @"480p", @"720p", @"1080p"];
}

@interface UIView (YTMProQuality)
- (id)_viewControllerForAncestor;
@end

// Enforce Audio Quality preference when supported by YTMSettings
%hook YTMSettings
- (NSInteger)audioQuality {
    if (!YTMUQ(@"YTMUltimateIsEnabled")) return %orig;
    NSInteger aq = YTMUQInt(@"audioQuality", 3);
    return aq == 0 ? %orig : aq;
}
%end

%hook YTMSettingsImpl
- (NSInteger)audioQuality {
    if (!YTMUQ(@"YTMUltimateIsEnabled")) return %orig;
    NSInteger aq = YTMUQInt(@"audioQuality", 3);
    return aq == 0 ? %orig : aq;
}
%end

// Cap or prefer selected video resolution on quality switch controller
%hook YTVideoQualitySwitchRedesignedController
- (void)setActiveVideoQuality:(id)quality {
    if (!YTMUQ(@"YTMUltimateIsEnabled")) { %orig; return; }
    %orig;
}
%end

%hook YTMNowPlayingView
- (void)layoutSubviews {
    %orig;
    NSInteger btnTag = 9093;
    UIButton *vqBtn = [self viewWithTag:btnTag];

    if (!YTMUQ(@"YTMUltimateIsEnabled")) {
        if (vqBtn) vqBtn.hidden = YES;
        return;
    }

    if (!vqBtn) {
        vqBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        vqBtn.tag = btnTag;
        vqBtn.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.78];
        vqBtn.layer.cornerRadius = 12.0;
        vqBtn.layer.borderWidth = 1.0;
        vqBtn.layer.borderColor = [UIColor colorWithRed:198/255.0 green:40/255.0 blue:40/255.0 alpha:0.65].CGColor;
        [vqBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        vqBtn.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
        vqBtn.contentEdgeInsets = UIEdgeInsetsMake(4, 10, 4, 10);
        [vqBtn addTarget:self action:@selector(ytmpro_selectVideoQuality:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:vqBtn];
    }

    // Show button when in Video mode (audioVideoMode == 1 or video view visible)
    BOOL isVideoMode = (YTMUQInt(@"audioVideoMode", 0) == 1);
    @try {
        id avMode = [self valueForKey:@"_audioVideoMode"];
        if (avMode && [avMode respondsToSelector:@selector(integerValue)]) {
            isVideoMode = ([avMode integerValue] == 1);
        }
    } @catch (NSException *ignored) {}

    vqBtn.hidden = !isVideoMode;
    if (!vqBtn.hidden) {
        NSArray<NSString *> *labels = YTMProVideoQualityLabels();
        NSInteger idx = YTMUQInt(@"videoQuality", 0);
        NSString *title = (idx >= 0 && idx < labels.count) ? labels[idx] : @"Auto";
        [vqBtn setTitle:[NSString stringWithFormat:@"%@ ▾", title] forState:UIControlStateNormal];
        [vqBtn sizeToFit];
        vqBtn.frame = CGRectMake(self.bounds.size.width - vqBtn.frame.size.width - 18.0, 56.0, vqBtn.frame.size.width, 26.0);
        [self bringSubviewToFront:vqBtn];
    }
}

%new
- (void)ytmpro_selectVideoQuality:(UIButton *)sender {
    UIViewController *vc = [self _viewControllerForAncestor];
    if (!vc) return;

    NSArray<NSString *> *labels = YTMProVideoQualityLabels();
    NSInteger current = YTMUQInt(@"videoQuality", 0);

    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:@"Video Quality"
                                                                   message:@"Select preferred video resolution"
                                                            preferredStyle:UIAlertControllerStyleActionSheet];

    for (NSInteger i = 0; i < labels.count; i++) {
        NSString *title = (i == current) ? [NSString stringWithFormat:@"✓ %@", labels[i]] : labels[i];
        [sheet addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
            NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];
            [dict setObject:@(i) forKey:@"videoQuality"];
            [defaults setObject:dict forKey:@"YTMUltimate"];
            [self setNeedsLayout];
        }]];
    }

    [sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [vc presentViewController:sheet animated:YES completion:nil];
}
%end

%ctor {
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"]];
    if (dict[@"videoQuality"] == nil) {
        [dict setObject:@(0) forKey:@"videoQuality"];
    }
    if (dict[@"audioQuality"] == nil) {
        [dict setObject:@(3) forKey:@"audioQuality"];
    }
    [[NSUserDefaults standardUserDefaults] setObject:dict forKey:@"YTMUltimate"];
}
