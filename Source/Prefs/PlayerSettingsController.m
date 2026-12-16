#import "PlayerSettingsController.h"
#import "EqualizerController.h"

@implementation PlayerSettingsController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = LOC(@"PLAYER_SETTINGS");
    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    self.tableView.translatesAutoresizingMaskIntoConstraints = NO;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.view addSubview:self.tableView];
    
    [NSLayoutConstraint activateConstraints:@[
        [self.tableView.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.tableView.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],
        [self.tableView.widthAnchor constraintEqualToAnchor:self.view.widthAnchor],
        [self.tableView.heightAnchor constraintEqualToAnchor:self.view.heightAnchor]
    ]];
}

#pragma mark - Table view stuff
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return UITableViewAutomaticDimension;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 7;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) {
        return 19;
    } if (section == 2) {
        return 3;
    } if (section == 3) {
        return 2;
    } if (section == 4) {
        return 2;
    } if (section == 6) {
        return 3;
    } else {
        return 1;
    }
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 4) return @"Stream Quality";
    if (section == 5) return @"Sleep Timer";
    if (section == 6) return @"Equalizer & Crossfade";
    return nil;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 3) {
        return LOC(@"SEEK_TIME_FOOTER");
    }

    return nil;
}

-(UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell"];

    if (cell == nil) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"cell"];
    }

    NSMutableDictionary *YTMUltimateDict = [NSMutableDictionary dictionaryWithDictionary:[[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"]];

    if (indexPath.section == 0) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"boolsCell"];
        
        NSArray *settingsData = @[
            @{@"title": LOC(@"DOWNLOAD_AUDIO"), @"desc": LOC(@"DOWNLOAD_AUDIO_DESC"), @"key": @"downloadAudio"},
            @{@"title": LOC(@"DOWNLOAD_COVER"), @"desc": LOC(@"DOWNLOAD_COVER_DESC"), @"key": @"downloadCoverImage"},
            @{@"title": LOC(@"PLAYBACK_RATE_BUTTON"), @"desc": LOC(@"PLAYBACK_RATE_BUTTON_DESC"), @"key": @"playbackRateButton"},
            @{@"title": LOC(@"SELECTABLE_LYRICS"), @"desc": LOC(@"SELECTABLE_LYRICS_DESC"), @"key": @"selectableLyrics"},
            @{@"title": LOC(@"VOLBAR"), @"desc": LOC(@"VOLBAR_DESC"), @"key": @"volBar"},
            @{@"title": LOC(@"NO_AUTORADIO"), @"desc": LOC(@"NO_AUTORADIO_DESC"), @"key": @"disableAutoRadio"},
            @{@"title": LOC(@"SKIP_CONTENT_WARNING"), @"desc": LOC(@"SKIP_CONTENT_WARNING_DESC"), @"key": @"skipWarning"},
            @{@"title": @"Block Telemetry", @"desc": @"Drop background log_event & analytics requests", @"key": @"blockTelemetry"},
            @{@"title": @"Clean Share Links", @"desc": @"Strip ?si= tracking from shared URLs", @"key": @"cleanShareLinks"},
            @{@"title": @"Picture-in-Picture (PiP)", @"desc": @"Keep videos in a floating PiP window", @"key": @"enablePiP"},
            @{@"title": @"Disable Loudness Norm", @"desc": @"Play audio at full dynamic range", @"key": @"disableLoudnessNorm"},
            @{@"title": @"Persist Shuffle & Repeat", @"desc": @"Remember shuffle/repeat state", @"key": @"persistShuffleRepeat"},
            @{@"title": @"Auto-Skip Disliked", @"desc": @"Skip disliked tracks automatically", @"key": @"autoSkipDisliked"},
            @{@"title": @"Return YouTube Dislike", @"desc": @"Show community dislike counts", @"key": @"returnDislikes"},
            @{@"title": @"Synced Lyrics (LRCLIB)", @"desc": @"Real-time .lrc lyrics with tap-to-seek", @"key": @"syncedLyrics"},
            @{@"title": @"Embed Download Metadata", @"desc": @"Write artist & title tags into .m4a", @"key": @"embedMetadata"},
            @{@"title": @"Audio-Reactive Equalizer", @"desc": @"Animated accent equalizer bar on player", @"key": @"audioReactiveEq"},
            @{@"title": @"Spinning Vinyl Mode", @"desc": @"Rotating circular album artwork on player", @"key": @"vinylMode"},
            @{@"title": @"Player Swipe Gestures", @"desc": @"Swipe left/right to skip, double-tap sides to seek", @"key": @"playerGestures"}
        ];

        NSDictionary *data = settingsData[indexPath.row];

        cell.textLabel.text = data[@"title"];
        cell.textLabel.adjustsFontSizeToFitWidth = YES;
        cell.detailTextLabel.text = data[@"desc"];
        cell.detailTextLabel.numberOfLines = 0;
        cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];

        ABCSwitch *switchControl = [[NSClassFromString(@"ABCSwitch") alloc] init];
        switchControl.onTintColor = [UIColor colorWithRed:30.0/255.0 green:150.0/255.0 blue:245.0/255.0 alpha:1.0];
        [switchControl addTarget:self action:@selector(toggleSwitch:) forControlEvents:UIControlEventValueChanged];
        switchControl.tag = indexPath.row;
        switchControl.on = [YTMUltimateDict[data[@"key"]] boolValue];
        cell.accessoryView = switchControl;

        return cell;
    }

    if (indexPath.section == 1) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"avCell"];
        cell.textLabel.text = LOC(@"AV_DEFAULT_MODE");

        UISegmentedControl *control = [[UISegmentedControl alloc] initWithItems:@[[UIImage systemImageNamed:@"music.note"], [UIImage systemImageNamed:@"film"]]];
        control.selectedSegmentIndex = [YTMUltimateDict[@"audioVideoMode"] integerValue];
        [control addTarget:self action:@selector(controlSelect:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = control;

        return cell;
    }

    if (indexPath.section == 2) {
        if (indexPath.row == 0) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"sbBoolCell"];

            cell.textLabel.text = LOC(@"SKIP_NONMUSIC_PARTS");
            cell.textLabel.adjustsFontSizeToFitWidth = YES;
            cell.detailTextLabel.text = LOC(@"SKIP_NONMUSIC_PARTS_DESC");
            cell.detailTextLabel.numberOfLines = 0;
            cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];

            ABCSwitch *switchControl = [[NSClassFromString(@"ABCSwitch") alloc] init];
            switchControl.onTintColor = [UIColor colorWithRed:30.0/255.0 green:150.0/255.0 blue:245.0/255.0 alpha:1.0];
            [switchControl addTarget:self action:@selector(toggleSBSwitch:) forControlEvents:UIControlEventValueChanged];
            switchControl.tag = indexPath.row;
            switchControl.on = [YTMUltimateDict[@"sponsorBlock"] boolValue];
            cell.accessoryView = switchControl;

            return cell;
        }

        if (indexPath.row == 1) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"sbBehaviorCell"];

            cell.textLabel.text = LOC(@"SB_BEHAVIOR");

            UISegmentedControl *control = [[UISegmentedControl alloc] initWithItems:@[LOC(@"SB_SKIP"), LOC(@"SB_ASK")]];
            control.selectedSegmentIndex = [YTMUltimateDict[@"sbSkipMode"] integerValue];
            [control addTarget:self action:@selector(controlSbSelect:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = control;

            return cell;
        }

        if (indexPath.row == 2) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"sbDurationCell"];

            cell.textLabel.text = LOC(@"SB_NOTIF_DURATION");
            cell.textLabel.adjustsFontSizeToFitWidth = YES;

            UITextField *textField = [[UITextField alloc] initWithFrame:CGRectMake(0, 0, 80, cell.contentView.frame.size.height)];
            textField.text = [NSString stringWithFormat:@"%ld", [YTMUltimateDict[@"sbDuration"] integerValue]];
            textField.font = [UIFont systemFontOfSize:13.0];
            textField.keyboardType = UIKeyboardTypeNumberPad;
            textField.textAlignment = NSTextAlignmentRight;
            textField.inputAccessoryView = [self KBToolbar:textField];
            textField.delegate = self;

            cell.accessoryView = textField;

            return cell;
        }
    }
    
    if (indexPath.section == 3) {
        if (indexPath.row == 0) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"seekButtonsCell"];

            cell.textLabel.text = LOC(@"SEEK_BUTTONS");
            cell.textLabel.numberOfLines = 0;

            ABCSwitch *seekButtons = [[NSClassFromString(@"ABCSwitch") alloc] init];
            seekButtons.onTintColor = [UIColor colorWithRed:30.0/255.0 green:150.0/255.0 blue:245.0/255.0 alpha:1.0];
            [seekButtons addTarget:self action:@selector(toggleSeekButtons:) forControlEvents:UIControlEventValueChanged];
            seekButtons.on = [YTMUltimateDict[@"seekButtons"] boolValue];
            cell.accessoryView = seekButtons;

            return cell;
        }

        if (indexPath.row == 1) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"seekTimeCell"];
            UISegmentedControl *seekTime = [[UISegmentedControl alloc] initWithItems:@[LOC(@"DEFAULT"), @"10", @"20", @"30", @"60"]];

            for (UIView *segmentView in seekTime.subviews) {
                for (UIView *subview in segmentView.subviews) {
                    if ([subview isKindOfClass:[UILabel class]]) {
                        UILabel *label = (UILabel *)subview;
                        label.adjustsFontSizeToFitWidth = YES;
                    }
                }
            }

            seekTime.selectedSegmentIndex = [YTMUltimateDict[@"seekTime"] integerValue];
            [seekTime addTarget:self action:@selector(seekTimeSelect:) forControlEvents:UIControlEventValueChanged];
            [cell.contentView addSubview:seekTime];
            seekTime.translatesAutoresizingMaskIntoConstraints = NO;
            [seekTime.centerYAnchor constraintEqualToAnchor:cell.contentView.centerYAnchor].active = YES;
            [seekTime.centerXAnchor constraintEqualToAnchor:cell.contentView.centerXAnchor].active = YES;
            [seekTime.leadingAnchor constraintEqualToAnchor:cell.contentView.leadingAnchor constant:5.0].active = YES;
            [seekTime.trailingAnchor constraintEqualToAnchor:cell.contentView.trailingAnchor constant:-5.0].active = YES;

            return cell;
        }
    }

    if (indexPath.section == 4) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"qualityCell"];
        if (indexPath.row == 0) {
            cell.textLabel.text = @"Video Quality";
            UISegmentedControl *vq = [[UISegmentedControl alloc] initWithItems:@[@"Auto", @"360p", @"480p", @"720p", @"1080p"]];
            vq.selectedSegmentIndex = YTMUltimateDict[@"videoQuality"] ? [YTMUltimateDict[@"videoQuality"] integerValue] : 0;
            [vq addTarget:self action:@selector(videoQualitySelect:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = vq;
        } else {
            cell.textLabel.text = @"Audio Quality";
            UISegmentedControl *aq = [[UISegmentedControl alloc] initWithItems:@[@"Auto", @"Low", @"Normal", @"High"]];
            aq.selectedSegmentIndex = YTMUltimateDict[@"audioQuality"] ? [YTMUltimateDict[@"audioQuality"] integerValue] : 3;
            [aq addTarget:self action:@selector(audioQualitySelect:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = aq;
        }
        return cell;
    }

    if (indexPath.section == 5) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"sleepCell"];
        cell.textLabel.text = @"Fade-Out Timer";
        UISegmentedControl *sleepCtrl = [[UISegmentedControl alloc] initWithItems:@[@"Off", @"15m", @"30m", @"45m", @"60m"]];
        NSInteger savedMins = [[NSUserDefaults standardUserDefaults] integerForKey:@"YTMProSleepTimerMinutes"];
        NSArray *minsArr = @[@0, @15, @30, @45, @60];
        NSUInteger idx = [minsArr indexOfObject:@(savedMins)];
        sleepCtrl.selectedSegmentIndex = (idx == NSNotFound) ? 0 : idx;
        [sleepCtrl addTarget:self action:@selector(sleepTimerSelect:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sleepCtrl;
        return cell;
    }

    if (indexPath.section == 6) {
        if (indexPath.row == 0) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"eqBoolCell"];
            cell.textLabel.text = @"Enable 5-Band Equalizer";
            cell.detailTextLabel.text = @"Use preset or custom frequency bands";
            cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
            ABCSwitch *eqSwitch = [[NSClassFromString(@"ABCSwitch") alloc] init];
            eqSwitch.onTintColor = [UIColor colorWithRed:220.0/255.0 green:42.0/255.0 blue:42.0/255.0 alpha:1.0];
            [eqSwitch addTarget:self action:@selector(toggleEQSwitch:) forControlEvents:UIControlEventValueChanged];
            eqSwitch.on = [YTMUltimateDict[@"eqEnabled"] boolValue];
            cell.accessoryView = eqSwitch;
            return cell;
        }
        if (indexPath.row == 1) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"eqConfigCell"];
            cell.textLabel.text = @"Equalizer Presets & Bands";
            NSArray *presets = @[@"Flat", @"Bass Boost", @"Metal / Rock", @"Vocal", @"Late Night", @"Custom"];
            NSInteger pIdx = YTMUltimateDict[@"eqPreset"] ? [YTMUltimateDict[@"eqPreset"] integerValue] : 0;
            cell.detailTextLabel.text = (pIdx >= 0 && pIdx < presets.count) ? presets[pIdx] : @"Flat";
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            return cell;
        }
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"cfCell"];
        cell.textLabel.text = @"Crossfade";
        UISegmentedControl *cfCtrl = [[UISegmentedControl alloc] initWithItems:@[@"Off", @"2s", @"4s", @"6s", @"8s"]];
        BOOL cfOn = [YTMUltimateDict[@"crossfadeEnabled"] boolValue];
        NSInteger cfDur = YTMUltimateDict[@"crossfadeDuration"] ? [YTMUltimateDict[@"crossfadeDuration"] integerValue] : 4;
        NSArray *durs = @[@0, @2, @4, @6, @8];
        NSUInteger idx = cfOn ? [durs indexOfObject:@(cfDur)] : 0;
        cfCtrl.selectedSegmentIndex = (idx == NSNotFound) ? 0 : idx;
        [cfCtrl addTarget:self action:@selector(crossfadeSelect:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = cfCtrl;
        return cell;
    }

    return cell;
}

- (BOOL)tableView:(UITableView *)tableView shouldHighlightRowAtIndexPath:(NSIndexPath *)indexPath {
    return (indexPath.section == 6 && indexPath.row == 1);
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 6 && indexPath.row == 1) {
        YTMProEqualizerController *eqVC = [[YTMProEqualizerController alloc] init];
        [self.navigationController pushViewController:eqVC animated:YES];
    }
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
}

- (void)toggleSwitch:(UISwitch *)sender {
    NSArray *settingsData = @[
        @{@"key": @"downloadAudio"},
        @{@"key": @"downloadCoverImage"},
        @{@"key": @"playbackRateButton"},
        @{@"key": @"selectableLyrics"},
        @{@"key": @"volBar"},
        @{@"key": @"disableAutoRadio"},
        @{@"key": @"skipWarning"},
        @{@"key": @"blockTelemetry"},
        @{@"key": @"cleanShareLinks"},
        @{@"key": @"enablePiP"},
        @{@"key": @"disableLoudnessNorm"},
        @{@"key": @"persistShuffleRepeat"},
        @{@"key": @"autoSkipDisliked"},
        @{@"key": @"returnDislikes"},
        @{@"key": @"syncedLyrics"},
        @{@"key": @"embedMetadata"},
        @{@"key": @"audioReactiveEq"},
        @{@"key": @"vinylMode"},
        @{@"key": @"playerGestures"},
    ];

    NSDictionary *data = settingsData[sender.tag];
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *YTMUltimateDict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];

    [YTMUltimateDict setObject:@([sender isOn]) forKey:data[@"key"]];
    [defaults setObject:YTMUltimateDict forKey:@"YTMUltimate"];
}

- (void)toggleSBSwitch:(UISwitch *)sender {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *YTMUltimateDict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];

    [YTMUltimateDict setObject:@([sender isOn]) forKey:@"sponsorBlock"];
    [defaults setObject:YTMUltimateDict forKey:@"YTMUltimate"];
}

- (void)controlSbSelect:(UISegmentedControl *)sender {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *YTMUltimateDict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];

    [YTMUltimateDict setObject:@(sender.selectedSegmentIndex) forKey:@"sbSkipMode"];
    [defaults setObject:YTMUltimateDict forKey:@"YTMUltimate"];
}

- (void)toggleSeekButtons:(UISwitch *)sender {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *YTMUltimateDict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];

    [YTMUltimateDict setObject:@([sender isOn]) forKey:@"seekButtons"];
    [defaults setObject:YTMUltimateDict forKey:@"YTMUltimate"];
}

- (void)controlSelect:(UISegmentedControl *)sender {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *YTMUltimateDict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];

    [YTMUltimateDict setObject:@(sender.selectedSegmentIndex) forKey:@"audioVideoMode"];
    [defaults setObject:YTMUltimateDict forKey:@"YTMUltimate"];
}

- (void)seekTimeSelect:(UISegmentedControl *)sender {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *YTMUltimateDict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];

    [YTMUltimateDict setObject:@(sender.selectedSegmentIndex) forKey:@"seekTime"];
    [defaults setObject:YTMUltimateDict forKey:@"YTMUltimate"];
}

- (void)videoQualitySelect:(UISegmentedControl *)sender {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *YTMUltimateDict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];

    [YTMUltimateDict setObject:@(sender.selectedSegmentIndex) forKey:@"videoQuality"];
    [defaults setObject:YTMUltimateDict forKey:@"YTMUltimate"];
}

- (void)audioQualitySelect:(UISegmentedControl *)sender {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *YTMUltimateDict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];

    [YTMUltimateDict setObject:@(sender.selectedSegmentIndex) forKey:@"audioQuality"];
    [defaults setObject:YTMUltimateDict forKey:@"YTMUltimate"];
}

- (void)sleepTimerSelect:(UISegmentedControl *)sender {
    NSArray *minsArr = @[@0, @15, @30, @45, @60];
    NSInteger mins = [minsArr[sender.selectedSegmentIndex] integerValue];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"YTMProSetSleepTimer" object:nil userInfo:@{@"minutes": @(mins)}];
}

- (void)toggleEQSwitch:(UISwitch *)sender {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];
    [dict setObject:@([sender isOn]) forKey:@"eqEnabled"];
    [defaults setObject:dict forKey:@"YTMUltimate"];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"YTMProEQUpdated" object:nil];
}

- (void)crossfadeSelect:(UISegmentedControl *)sender {
    NSArray *durs = @[@0, @2, @4, @6, @8];
    NSInteger dur = [durs[sender.selectedSegmentIndex] integerValue];
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];
    [dict setObject:@(dur > 0) forKey:@"crossfadeEnabled"];
    if (dur > 0) [dict setObject:@(dur) forKey:@"crossfadeDuration"];
    [defaults setObject:dict forKey:@"YTMUltimate"];
}

- (void)textFieldDidEndEditing:(UITextField *)textField {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *YTMUltimateDict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];

    NSArray *emptyVals = @[@"", @"0"];
    if ([emptyVals containsObject:textField.text]) {
        [YTMUltimateDict setObject:@(10) forKey:@"sbDuration"];
    } else {
        [YTMUltimateDict setObject:@([textField.text integerValue]) forKey:@"sbDuration"];
    }

    [defaults setObject:YTMUltimateDict forKey:@"YTMUltimate"];

    textField.text = [NSString stringWithFormat:@"%ld", [YTMUltimateDict[@"sbDuration"] integerValue]];
}

- (UIView *)KBToolbar:(UITextField *)textField {
    UIToolbar *toolbar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, CGRectGetWidth(self.view.frame), 44)];
    toolbar.barStyle = UIBarStyleDefault;

    UIBarButtonItem *flexibleSpace = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil];
    UIBarButtonItem *hideKeyboardButton = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(hideKeyboard)];

    [toolbar setItems:@[flexibleSpace, hideKeyboardButton]];

    return toolbar;
}

- (void)hideKeyboard {
    [self.view endEditing:YES];
}

@end