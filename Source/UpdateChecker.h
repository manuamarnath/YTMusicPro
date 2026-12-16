#import <UIKit/UIKit.h>

@interface YTMProUpdateChecker : NSObject
+ (void)checkForUpdatesOnLaunch;
+ (void)checkForUpdatesManuallyFromViewController:(UIViewController *)viewController;
@end
