#import "EqualizerController.h"
#import "../Utils/YTMProAccent.h"

@implementation YTMProEqualizerController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"5-Band Equalizer";
    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleInsetGrouped];
    self.tableView.translatesAutoresizingMaskIntoConstraints = NO;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    [self.view addSubview:self.tableView];

    [NSLayoutConstraint activateConstraints:@[
        [self.tableView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [self.tableView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [self.tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor]
    ]];
}

- (NSArray<NSString *> *)presetNames {
    return @[@"Flat", @"Bass Boost", @"Metal / Rock", @"Vocal", @"Late Night", @"Custom"];
}

- (NSArray<NSArray<NSNumber *> *> *)presetBands {
    return @[
        @[@0, @0, @0, @0, @0],         // Flat
        @[@7, @5, @1, @-1, @0],        // Bass Boost
        @[@5, @2, @-2, @4, @6],        // Metal / Rock
        @[@-2, @1, @5, @4, @1],        // Vocal
        @[@3, @2, @0, @-2, @-3],       // Late Night
        @[@0, @0, @0, @0, @0]          // Custom
    ];
}

- (NSArray<NSString *> *)bandLabels {
    return @[@"60 Hz", @"230 Hz", @"910 Hz", @"3.6 kHz", @"14 kHz"];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 2;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section == 0 ? @"Presets" : @"Frequency Bands (-12 dB to +12 dB)";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? [self presetNames].count : 5;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *dict = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];

    if (indexPath.section == 0) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"presetCell"];
        if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"presetCell"];
        NSInteger active = dict[@"eqPreset"] ? [dict[@"eqPreset"] integerValue] : 0;
        cell.textLabel.text = [self presetNames][indexPath.row];
        cell.accessoryType = (active == indexPath.row) ? UITableViewCellAccessoryCheckmark : UITableViewCellAccessoryNone;
        return cell;
    }

    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    NSArray *bands = dict[@"eqBands"] ?: @[@0, @0, @0, @0, @0];
    float val = (indexPath.row < bands.count) ? [bands[indexPath.row] floatValue] : 0.0f;

    cell.textLabel.text = [NSString stringWithFormat:@"%@ (%+.0f dB)", [self bandLabels][indexPath.row], val];
    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(0, 0, 170, 30)];
    slider.minimumValue = -12.0f;
    slider.maximumValue = 12.0f;
    slider.value = val;
    slider.minimumTrackTintColor = YTMProAccentColor();
    slider.tag = indexPath.row;
    [slider addTarget:self action:@selector(bandChanged:) forControlEvents:UIControlEventValueChanged];
    cell.accessoryView = slider;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == 0) {
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];
        [dict setObject:@(indexPath.row) forKey:@"eqPreset"];
        if (indexPath.row < 5) {
            [dict setObject:[self presetBands][indexPath.row] forKey:@"eqBands"];
        }
        [defaults setObject:dict forKey:@"YTMUltimate"];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"YTMProEQUpdated" object:nil];
        [tableView reloadData];
    }
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
}

- (void)bandChanged:(UISlider *)sender {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[defaults dictionaryForKey:@"YTMUltimate"]];
    NSMutableArray *bands = [NSMutableArray arrayWithArray:(dict[@"eqBands"] ?: @[@0, @0, @0, @0, @0])];
    while (bands.count < 5) [bands addObject:@(0)];
    bands[sender.tag] = @(roundf(sender.value));
    [dict setObject:bands forKey:@"eqBands"];
    [dict setObject:@(5) forKey:@"eqPreset"]; // Custom
    [defaults setObject:dict forKey:@"YTMUltimate"];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"YTMProEQUpdated" object:nil];

    UITableViewCell *cell = [self.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:sender.tag inSection:1]];
    cell.textLabel.text = [NSString stringWithFormat:@"%@ (%+.0f dB)", [self bandLabels][sender.tag], roundf(sender.value)];
    [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:0] withRowAnimation:UITableViewRowAnimationNone];
}

@end
