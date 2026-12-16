#import "ThemeSettingsController.h"

@implementation ThemeSettingsController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = LOC(@"THEME_SETTINGS");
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
    return 3;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) return @"Theme Mode";
    if (section == 1) return @"Accent Color";
    return @"Notch, Island & Display";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 5;
    if (section == 1) return 5;
    return 5;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSMutableDictionary *YTMUltimateDict = [NSMutableDictionary dictionaryWithDictionary:[[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"]];

    if (indexPath.section == 0) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"modeCell"];
        if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"modeCell"];

        NSArray *modes = @[
            @{@"title": @"Dark Crimson", @"desc": @"Pitch-black base, grunge texture & crimson player icons"},
            @{@"title": @"Custom AMOLED", @"desc": @"Pitch-black #000000 base + crimson player icons & subtle texture"},
            @{@"title": @"AMOLED (Pitch Black)", @"desc": @"Full pitch-black #000000 everywhere"},
            @{@"title": @"Dark", @"desc": @"Standard YouTube Music dark theme"},
            @{@"title": @"Light", @"desc": @"Force light appearance across the app"}
        ];

        NSDictionary *mode = modes[indexPath.row];
        NSInteger activeMode = YTMUltimateDict[@"themeMode"] ? [YTMUltimateDict[@"themeMode"] integerValue] : 0;

        cell.textLabel.text = mode[@"title"];
        cell.textLabel.adjustsFontSizeToFitWidth = YES;
        cell.detailTextLabel.text = mode[@"desc"];
        cell.detailTextLabel.numberOfLines = 0;
        cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
        cell.accessoryView = nil;
        cell.accessoryType = (activeMode == indexPath.row) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
        return cell;
    }

    if (indexPath.section == 1) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"accentCell"];
        if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"accentCell"];

        NSArray *accents = @[@"Blood Red", @"Neon Cyan", @"Gold", @"Toxic Green", @"Pure White"];
        NSInteger activeAccent = YTMUltimateDict[@"accentColor"] ? [YTMUltimateDict[@"accentColor"] integerValue] : 0;

        cell.textLabel.text = accents[indexPath.row];
        cell.accessoryView = nil;
        cell.accessoryType = (activeAccent == indexPath.row) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
        return cell;
    }

    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"optionCell"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"optionCell"];

    NSArray *options = @[
        @{@"title": LOC(@"OLED_DARK_KEYBOARD"), @"desc": LOC(@"OLED_DARK_KEYBOARD_DESC"), @"key": @"oledKeyboard"},
        @{@"title": LOC(@"LOW_CONTRAST"), @"desc": LOC(@"LOW_CONTRAST_DESC"), @"key": @"lowContrast"},
        @{@"title": @"Notch / Island Glow", @"desc": @"Pulsing accent aura along the top notch or Dynamic Island", @"key": @"notchGlow"},
        @{@"title": @"Notch Mini-EQ & Ticker", @"desc": @"Compact track marquee & equalizer bars beside notch", @"key": @"notchTicker"},
        @{@"title": @"Hide Home Indicator", @"desc": @"Auto-hide bottom home bar in Now Playing & Video", @"key": @"hideHomeIndicator"}
    ];

    NSDictionary *data = options[indexPath.row];
    cell.textLabel.text = data[@"title"];
    cell.textLabel.adjustsFontSizeToFitWidth = YES;
    cell.detailTextLabel.text = data[@"desc"];
    cell.detailTextLabel.numberOfLines = 0;
    cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
    cell.accessoryType = UITableViewCellAccessoryNone;

    ABCSwitch *switchControl = [[NSClassFromString(@"ABCSwitch") alloc] init];
    switchControl.onTintColor = [UIColor colorWithRed:220.0/255.0 green:42.0/255.0 blue:42.0/255.0 alpha:1.0];
    [switchControl addTarget:self action:@selector(toggleSwitch:) forControlEvents:UIControlEventValueChanged];
    switchControl.tag = indexPath.row;
    switchControl.on = [YTMUltimateDict[data[@"key"]] boolValue];
    cell.accessoryView = switchControl;

    return cell;
}

- (BOOL)tableView:(UITableView *)tableView shouldHighlightRowAtIndexPath:(NSIndexPath *)indexPath {
    return indexPath.section == 0 || indexPath.section == 1;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];

    if (indexPath.section == 0) {
        NSInteger mode = indexPath.row;
        [dict setObject:@(mode) forKey:@"themeMode"];
        [dict setObject:@(mode == 0 || mode == 1 || mode == 2) forKey:@"oledTheme"];
        [dict setObject:@(mode == 0 || mode == 1) forKey:@"customPlayerTheme"];
        [defaults setObject:dict forKey:@"YTMUltimate"];
        [tableView reloadSections:[NSIndexSet indexSetWithIndex:0] withRowAnimation:UITableViewRowAnimationNone];
    } else if (indexPath.section == 1) {
        [dict setObject:@(indexPath.row) forKey:@"accentColor"];
        [defaults setObject:dict forKey:@"YTMUltimate"];
        [tableView reloadSections:[NSIndexSet indexSetWithIndex:1] withRowAnimation:UITableViewRowAnimationNone];
    }

    [tableView deselectRowAtIndexPath:indexPath animated:YES];
}

- (void)toggleSwitch:(UISwitch *)sender {
    NSArray *options = @[
        @{@"key": @"oledKeyboard"},
        @{@"key": @"lowContrast"},
        @{@"key": @"notchGlow"},
        @{@"key": @"notchTicker"},
        @{@"key": @"hideHomeIndicator"}
    ];

    NSDictionary *data = options[sender.tag];
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *YTMUltimateDict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];

    [YTMUltimateDict setObject:@([sender isOn]) forKey:data[@"key"]];
    [defaults setObject:YTMUltimateDict forKey:@"YTMUltimate"];
}

@end
