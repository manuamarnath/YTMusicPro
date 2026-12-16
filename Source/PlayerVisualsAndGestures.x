#import <UIKit/UIKit.h>
#import <MediaPlayer/MediaPlayer.h>
#import "Utils/YTMProAccent.h"
#import "Headers/YTMNowPlayingView.h"
#import "Headers/YTMNowPlayingViewController.h"
#import "Headers/YTPlayerViewController.h"

static BOOL YTMUVG(NSString *key) {
    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    return [dict[key] boolValue];
}

@interface UIView (YTMProVisuals)
- (id)_viewControllerForAncestor;
@end

#pragma mark - Spinning Vinyl & Player Gestures
%hook YTMNowPlayingView
- (void)layoutSubviews {
    %orig;
    if (!YTMUVG(@"YTMUltimateIsEnabled")) return;

    // 1. Spinning Vinyl Mode on artwork view
    UIView *artView = nil;
    @try {
        artView = [self valueForKey:@"_playerView"];
        if (!artView) artView = [self valueForKey:@"_thumbnailView"];
    } @catch (NSException *ignored) {}

    if (artView && [artView isKindOfClass:[UIView class]]) {
        if (YTMUVG(@"vinylMode")) {
            artView.layer.cornerRadius = MIN(artView.bounds.size.width, artView.bounds.size.height) / 2.0;
            artView.clipsToBounds = YES;
            artView.layer.borderWidth = 2.0;
            artView.layer.borderColor = [YTMProAccentColor() colorWithAlphaComponent:0.75].CGColor;
            if (![artView.layer animationForKey:@"ytmProVinylSpin"]) {
                CABasicAnimation *spin = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
                spin.fromValue = @(0.0);
                spin.toValue = @(M_PI * 2.0);
                spin.duration = 14.0;
                spin.repeatCount = HUGE_VALF;
                [artView.layer addAnimation:spin forKey:@"ytmProVinylSpin"];
            }
        } else {
            [artView.layer removeAnimationForKey:@"ytmProVinylSpin"];
            artView.layer.borderWidth = 0.0;
        }
    }

    // 2. Player Swipe & Double-Tap Gestures (attach once)
    if (YTMUVG(@"playerGestures") && !objc_getAssociatedObject(self, "ytmProGesturesAdded")) {
        objc_setAssociatedObject(self, "ytmProGesturesAdded", @(YES), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

        UISwipeGestureRecognizer *swipeLeft = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(ytmpro_handleSwipeLeft:)];
        swipeLeft.direction = UISwipeGestureRecognizerDirectionLeft;
        [self addGestureRecognizer:swipeLeft];

        UISwipeGestureRecognizer *swipeRight = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(ytmpro_handleSwipeRight:)];
        swipeRight.direction = UISwipeGestureRecognizerDirectionRight;
        [self addGestureRecognizer:swipeRight];

        UITapGestureRecognizer *doubleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(ytmpro_handleDoubleTap:)];
        doubleTap.numberOfTapsRequired = 2;
        [self addGestureRecognizer:doubleTap];
    }
}

%new
- (void)ytmpro_handleSwipeLeft:(UISwipeGestureRecognizer *)gesture {
    if (!YTMUVG(@"playerGestures")) return;
    id vc = [self _viewControllerForAncestor];
    if ([vc respondsToSelector:@selector(didTapNextButton)]) {
        [vc performSelector:@selector(didTapNextButton)];
    }
}

%new
- (void)ytmpro_handleSwipeRight:(UISwipeGestureRecognizer *)gesture {
    if (!YTMUVG(@"playerGestures")) return;
    id vc = [self _viewControllerForAncestor];
    if ([vc respondsToSelector:@selector(didTapPrevButton)]) {
        [vc performSelector:@selector(didTapPrevButton)];
    }
}

%new
- (void)ytmpro_handleDoubleTap:(UITapGestureRecognizer *)gesture {
    if (!YTMUVG(@"playerGestures")) return;
    CGPoint pt = [gesture locationInView:self];
    id vc = [self _viewControllerForAncestor];
    if (pt.x < self.bounds.size.width / 2.0) {
        if ([vc respondsToSelector:@selector(didTapSeekBackwardButton)]) {
            [vc performSelector:@selector(didTapSeekBackwardButton)];
        }
    } else {
        if ([vc respondsToSelector:@selector(didTapSeekForwardButton)]) {
            [vc performSelector:@selector(didTapSeekForwardButton)];
        }
    }
}
%end

%ctor {
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"]];
    if (dict[@"audioReactiveEq"] == nil) [dict setObject:@(1) forKey:@"audioReactiveEq"];
    if (dict[@"vinylMode"] == nil) [dict setObject:@(0) forKey:@"vinylMode"];
    if (dict[@"playerGestures"] == nil) [dict setObject:@(0) forKey:@"playerGestures"];
    if (dict[@"accentColor"] == nil) [dict setObject:@(0) forKey:@"accentColor"];
    [[NSUserDefaults standardUserDefaults] setObject:dict forKey:@"YTMUltimate"];
}
