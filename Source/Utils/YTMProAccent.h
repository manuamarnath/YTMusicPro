#import <UIKit/UIKit.h>

static inline UIColor *YTMProAccentColor(void) {
    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    NSInteger idx = dict[@"accentColor"] ? [dict[@"accentColor"] integerValue] : 0;
    switch (idx) {
        case 1: return [UIColor colorWithRed:0.0 green:0.90 blue:1.0 alpha:1.0];   // Neon Cyan
        case 2: return [UIColor colorWithRed:1.0 green:0.80 blue:0.20 alpha:1.0];  // Gold
        case 3: return [UIColor colorWithRed:0.22 green:0.95 blue:0.38 alpha:1.0]; // Toxic Green
        case 4: return [UIColor whiteColor];                                       // Pure White
        default: return [UIColor colorWithRed:0.86 green:0.16 blue:0.16 alpha:1.0]; // Blood Red
    }
}
