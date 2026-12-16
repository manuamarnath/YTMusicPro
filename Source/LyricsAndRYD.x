#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "Headers/YTPlayerViewController.h"
#import "Headers/YTMNowPlayingView.h"
#import "Headers/YTMToastController.h"

static BOOL YTMULR(NSString *key) {
    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    return [dict[key] boolValue];
}

@interface UIView (YTMProLyrics)
- (id)_viewControllerForAncestor;
@end

#pragma mark - Synced Lyrics Modal Controller (LRCLIB)
@interface YTMProSyncedLyricsController : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSArray<NSDictionary *> *lines; // @{@"time": @sec, @"text": @"..."}
@property (nonatomic, weak) YTPlayerViewController *playerVC;
@property (nonatomic, strong) NSTimer *syncTimer;
@property (nonatomic, assign) NSInteger activeIndex;
@end

@implementation YTMProSyncedLyricsController
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    self.title = @"Synced Lyrics";
    self.activeIndex = -1;

    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithImage:[UIImage systemImageNamed:@"xmark"]
                                                                             style:UIBarButtonItemStylePlain
                                                                            target:self
                                                                            action:@selector(closeTapped)];

    self.tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
    self.tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.tableView.backgroundColor = [UIColor blackColor];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.view addSubview:self.tableView];

    self.syncTimer = [NSTimer scheduledTimerWithTimeInterval:0.4 repeats:YES block:^(NSTimer *t) {
        if (!self.playerVC || self.lines.count == 0) return;
        double current = self.playerVC.currentVideoMediaTime;
        NSInteger matched = -1;
        for (NSInteger i = 0; i < self.lines.count; i++) {
            double lt = [self.lines[i][@"time"] doubleValue];
            if (current >= lt) matched = i;
            else break;
        }
        if (matched != self.activeIndex && matched >= 0) {
            self.activeIndex = matched;
            [self.tableView reloadData];
            NSIndexPath *ip = [NSIndexPath indexPathForRow:matched inSection:0];
            [self.tableView scrollToRowAtIndexPath:ip atScrollPosition:UITableViewScrollPositionMiddle animated:YES];
        }
    }];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.syncTimer invalidate];
    self.syncTimer = nil;
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.lines.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"lrcCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"lrcCell"];
        cell.backgroundColor = [UIColor blackColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.textLabel.numberOfLines = 0;
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
    }
    BOOL isActive = (indexPath.row == self.activeIndex);
    cell.textLabel.text = self.lines[indexPath.row][@"text"];
    cell.textLabel.font = isActive ? [UIFont boldSystemFontOfSize:19.0] : [UIFont systemFontOfSize:16.0];
    cell.textLabel.textColor = isActive ? [UIColor colorWithRed:1.0 green:0.32 blue:0.32 alpha:1.0] : [UIColor colorWithWhite:0.55 alpha:1.0];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    double seekSec = [self.lines[indexPath.row][@"time"] doubleValue];
    if (self.playerVC) {
        [self.playerVC seekToTime:seekSec];
    }
}
@end

static NSArray<NSDictionary *> *YTMProParseLRC(NSString *lrcText) {
    if (!lrcText.length) return @[];
    NSMutableArray *result = [NSMutableArray array];
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"\\[(\\d{2}):(\\d{2})\\.(\\d{2,3})\\](.*)" options:0 error:nil];
    for (NSString *line in [lrcText componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
        NSTextCheckingResult *m = [regex firstMatchInString:line options:0 range:NSMakeRange(0, line.length)];
        if (m && m.numberOfRanges >= 5) {
            double min = [[line substringWithRange:[m rangeAtIndex:1]] doubleValue];
            double sec = [[line substringWithRange:[m rangeAtIndex:2]] doubleValue];
            NSString *msStr = [line substringWithRange:[m rangeAtIndex:3]];
            double ms = [msStr doubleValue] / (msStr.length == 3 ? 1000.0 : 100.0);
            NSString *txt = [[line substringWithRange:[m rangeAtIndex:4]] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            if (txt.length > 0) {
                [result addObject:@{@"time": @(min * 60.0 + sec + ms), @"text": txt}];
            }
        }
    }
    return result;
}

static __weak YTPlayerViewController *gActivePlayerVC = nil;
static NSString *gCurrentTrackTitle = nil;
static NSString *gCurrentArtistName = nil;
static NSString *gCurrentDislikesText = nil;

%hook YTPlayerViewController
- (void)playbackController:(id)arg1 didActivateVideo:(id)arg2 withPlaybackData:(id)arg3 {
    %orig;
    gActivePlayerVC = self;
    gCurrentDislikesText = nil;

    @try {
        id playerResponse = [arg3 valueForKey:@"playerResponse"];
        id videoDetails = [playerResponse valueForKey:@"videoDetails"];
        gCurrentTrackTitle = [videoDetails valueForKey:@"title"];
        gCurrentArtistName = [videoDetails valueForKey:@"author"];
    } @catch (NSException *ignored) {}

    if (!YTMULR(@"YTMUltimateIsEnabled")) return;

    // Return YouTube Dislike lookup
    if (YTMULR(@"returnDislikes") && self.currentVideoID.length > 0) {
        NSString *vid = [self.currentVideoID copy];
        NSURL *rydURL = [NSURL URLWithString:[NSString stringWithFormat:@"https://returnyoutubedislikeapi.com/votes?videoId=%@", vid]];
        [[[NSURLSession sharedSession] dataTaskWithURL:rydURL completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            if (error || !data) return;
            NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            NSNumber *dislikes = json[@"dislikes"];
            if ([dislikes isKindOfClass:[NSNumber class]]) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    gCurrentDislikesText = [NSString stringWithFormat:@"👎 %@", dislikes];
                });
            }
        }] resume];
    }
}
%end

%hook YTMNowPlayingView
- (void)layoutSubviews {
    %orig;
    NSInteger lrcTag = 9094;
    UIButton *lrcBtn = [self viewWithTag:lrcTag];

    if (!YTMULR(@"YTMUltimateIsEnabled") || !YTMULR(@"syncedLyrics")) {
        if (lrcBtn) lrcBtn.hidden = YES;
        return;
    }

    if (!lrcBtn) {
        lrcBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        lrcBtn.tag = lrcTag;
        lrcBtn.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.78];
        lrcBtn.layer.cornerRadius = 12.0;
        lrcBtn.layer.borderWidth = 1.0;
        lrcBtn.layer.borderColor = [UIColor colorWithRed:198/255.0 green:40/255.0 blue:40/255.0 alpha:0.65].CGColor;
        [lrcBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        lrcBtn.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
        lrcBtn.contentEdgeInsets = UIEdgeInsetsMake(4, 10, 4, 10);
        [lrcBtn addTarget:self action:@selector(ytmpro_openSyncedLyrics:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:lrcBtn];
    }

    lrcBtn.hidden = NO;
    NSString *label = gCurrentDislikesText.length ? [NSString stringWithFormat:@"LRC • %@", gCurrentDislikesText] : @"LRC";
    [lrcBtn setTitle:label forState:UIControlStateNormal];
    [lrcBtn sizeToFit];
    lrcBtn.frame = CGRectMake(56.0, 12.0, lrcBtn.frame.size.width, 26.0);
    [self bringSubviewToFront:lrcBtn];
}

%new
- (void)ytmpro_openSyncedLyrics:(UIButton *)sender {
    UIViewController *vc = [self _viewControllerForAncestor];
    if (!vc || !gCurrentTrackTitle.length) return;

    NSString *t = [gCurrentTrackTitle stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]] ?: @"";
    NSString *a = [gCurrentArtistName stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]] ?: @"";
    NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"https://lrclib.net/api/get?track_name=%@&artist_name=%@", t, a]];

    [[[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSDictionary *json = (data && !error) ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
        NSArray *parsed = YTMProParseLRC(json[@"syncedLyrics"]);
        dispatch_async(dispatch_get_main_queue(), ^{
            if (parsed.count == 0) {
                UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Synced Lyrics"
                                                                               message:@"No synced .lrc lyrics found on LRCLIB for this track."
                                                                        preferredStyle:UIAlertControllerStyleAlert];
                [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
                [vc presentViewController:alert animated:YES completion:nil];
                return;
            }
            YTMProSyncedLyricsController *lrcVC = [[YTMProSyncedLyricsController alloc] init];
            lrcVC.lines = parsed;
            lrcVC.playerVC = gActivePlayerVC;
            UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:lrcVC];
            [vc presentViewController:nav animated:YES completion:nil];
        });
    }] resume];
}
%end

%ctor {
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"]];
    if (dict[@"returnDislikes"] == nil) [dict setObject:@(1) forKey:@"returnDislikes"];
    if (dict[@"syncedLyrics"] == nil) [dict setObject:@(1) forKey:@"syncedLyrics"];
    [[NSUserDefaults standardUserDefaults] setObject:dict forKey:@"YTMUltimate"];
}
