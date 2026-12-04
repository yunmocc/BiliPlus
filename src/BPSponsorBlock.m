#import "BPSponsorBlock.h"
#import "BPPreferences.h"
#import "BPCDN.h"
#import <objc/message.h>

@implementation BPSponsorSegment
@end

@interface BPSponsorBlock ()
@property(nonatomic, copy) NSString *bvid;
@property(nonatomic, strong) NSArray<BPSponsorSegment *> *segments;
@property(nonatomic, strong) UIButton *skipButton;
@property(nonatomic, weak) UIView *trackView;
@property(nonatomic, assign) double duration;
@property(nonatomic, assign) double lastTime;
@property(nonatomic, assign) double lastSkipTime;
@end

@implementation BPSponsorBlock

+ (instancetype)shared {
    static BPSponsorBlock *block;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        block = [BPSponsorBlock new];
    });
    return block;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _segments = @[];
        _lastSkipTime = -100;
    }
    return self;
}

- (void)setBVID:(NSString *)bvid {
    if (!bvid.length || [bvid isEqualToString:self.bvid]) return;
    self.bvid = bvid;
    [BPMediaRegistry shared].bvid = bvid;
    [self fetchSegments];
}

- (NSString *)categoryQuery {
    NSMutableArray *categories = [NSMutableArray array];
    NSDictionary *map = @{
        @"sponsor": @"sb.cat.sponsor",
        @"selfpromo": @"sb.cat.selfpromo",
        @"interaction": @"sb.cat.interaction",
        @"poi": @"sb.cat.poi",
        @"intro": @"sb.cat.intro",
        @"outro": @"sb.cat.outro",
        @"preview": @"sb.cat.preview",
        @"filler": @"sb.cat.filler",
        @"music_offtopic": @"sb.cat.music_offtopic",
    };
    for (NSString *category in map) {
        if (BPBool(map[category])) [categories addObject:category];
    }
    return [categories componentsJoinedByString:@","];
}

- (void)fetchSegments {
    if (!BPBool(BPKeySBEnabled) || !self.bvid.length) return;
    NSString *base = BPString(BPKeySBServer) ?: @"https://bsbsb.top/api";
    if ([base hasSuffix:@"/"]) base = [base substringToIndex:base.length - 1];
    NSString *categories = [self categoryQuery];
    NSString *urlString = [NSString stringWithFormat:@"%@/skipSegments?videoID=%@&categories=%@",
                           base, self.bvid, categories];
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) return;

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.timeoutInterval = 8.0;
    [request setValue:@"BiliPlus" forHTTPHeaderField:@"origin"];
    [request setValue:@"0.1.0" forHTTPHeaderField:@"x-ext-version"];

    NSURLSessionDataTask *task = [NSURLSession.sharedSession dataTaskWithRequest:request
                                                              completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error || !data.length) return;
        id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        NSArray *rawSegments = nil;
        if ([json isKindOfClass:[NSArray class]]) rawSegments = json;
        else if ([json isKindOfClass:[NSDictionary class]]) rawSegments = json[@"segments"];
        if (![rawSegments isKindOfClass:[NSArray class]]) return;

        NSMutableArray *parsed = [NSMutableArray array];
        for (NSDictionary *dict in rawSegments) {
            if (![dict isKindOfClass:[NSDictionary class]]) continue;
            NSArray *range = dict[@"segment"];
            if (![range isKindOfClass:[NSArray class]] || range.count < 2) continue;
            BPSponsorSegment *segment = [BPSponsorSegment new];
            segment.start = [range[0] doubleValue];
            segment.end = [range[1] doubleValue];
            segment.category = dict[@"category"] ?: @"sponsor";
            segment.UUID = dict[@"UUID"];
            if (segment.end > segment.start) [parsed addObject:segment];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            self.segments = parsed;
            NSLog(@"[BiliPlus] SponsorBlock segments: %lu", (unsigned long)parsed.count);
            [self refreshProgressView:self.trackView];
        });
    }];
    [task resume];
}

- (BPSponsorSegment *)segmentAtTime:(double)time {
    for (BPSponsorSegment *segment in self.segments) {
        if (time >= segment.start && time < segment.end) return segment;
    }
    return nil;
}

- (void)handleTime:(double)time duration:(double)duration {
    if (!BPBool(BPKeySBEnabled)) {
        [self hideButton];
        return;
    }
    self.duration = duration;
    self.lastTime = time;
    BPSponsorSegment *segment = [self segmentAtTime:time];
    if (!segment) {
        [self hideButton];
        return;
    }

    if (BPBool(BPKeySBAutoSkip) && time - self.lastSkipTime > 1.0) {
        self.lastSkipTime = time;
        [self seekTo:segment.end];
        return;
    }

    if (BPBool(BPKeySBShowButton)) {
        [self showButtonForSegment:segment];
    }
}

- (void)seekTo:(double)time {
    BPSponsorSeekTo(time);
}

- (void)showButtonForSegment:(BPSponsorSegment *)segment {
    if (!self.skipButton) {
        self.skipButton = [UIButton buttonWithType:UIButtonTypeSystem];
        self.skipButton.backgroundColor = [UIColor colorWithWhite:0 alpha:0.72];
        self.skipButton.layer.cornerRadius = 8;
        self.skipButton.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
        [self.skipButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        [self.skipButton addTarget:self action:@selector(skipButtonTapped) forControlEvents:UIControlEventTouchUpInside];
    }
    [self.skipButton setTitle:[NSString stringWithFormat:@"跳过%@", BPSponsorCategoryName(segment.category)]
                     forState:UIControlStateNormal];
    UIWindow *window = BPTopViewController().view.window;
    if (!window) {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:[UIWindowScene class]]) continue;
            window = ((UIWindowScene *)scene).windows.firstObject;
            if (window) break;
        }
    }
    if (!window) return;
    if (!self.skipButton.superview) [window addSubview:self.skipButton];
    CGSize size = CGSizeMake(132, 38);
    self.skipButton.frame = CGRectMake(window.bounds.size.width - size.width - 16,
                                       window.bounds.size.height - size.height - 96,
                                       size.width, size.height);
    self.skipButton.hidden = NO;
}

- (void)hideButton {
    if (BPBool(BPKeySBHideAfterSkip)) self.skipButton.hidden = YES;
}

- (void)skipButtonTapped {
    BPSponsorSegment *segment = [self segmentAtTime:self.lastTime];
    if (!segment) {
        NSArray *sorted = [self.segments sortedArrayUsingComparator:^NSComparisonResult(BPSponsorSegment *a, BPSponsorSegment *b) {
            return a.start < b.start ? NSOrderedAscending : NSOrderedDescending;
        }];
        for (BPSponsorSegment *candidate in sorted) {
            if (candidate.start >= self.lastTime) { segment = candidate; break; }
        }
    }
    if (segment) {
        self.lastSkipTime = self.lastTime;
        [self seekTo:segment.end];
    }
    self.skipButton.hidden = YES;
}

- (NSString *)statusText {
    NSMutableString *text = [NSMutableString string];
    [text appendFormat:@"BVID：%@\n", self.bvid ?: @"未获取"];
    [text appendFormat:@"片段数：%lu\n", (unsigned long)self.segments.count];
    [text appendFormat:@"服务器：%@\n", BPString(BPKeySBServer) ?: @"https://bsbsb.top/api"];
    [text appendFormat:@"自动跳过：%@\n", BPBool(BPKeySBAutoSkip) ? @"开" : @"关"];
    [text appendFormat:@"显示按钮：%@\n", BPBool(BPKeySBShowButton) ? @"开" : @"关"];
    return text;
}

- (void)refreshProgressView:(UIView *)trackView {
    if (!trackView) return;
    self.trackView = trackView;
    UIView *overlay = [trackView viewWithTag:0x42494C50];
    if (!overlay) {
        overlay = [[UIView alloc] initWithFrame:trackView.bounds];
        overlay.tag = 0x42494C50;
        overlay.userInteractionEnabled = NO;
        overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [trackView addSubview:overlay];
    }
    for (UIView *subview in [overlay.subviews copy]) [subview removeFromSuperview];
    if (self.duration <= 0) return;
    for (BPSponsorSegment *segment in self.segments) {
        CGFloat x = overlay.bounds.size.width * (segment.start / self.duration);
        CGFloat width = overlay.bounds.size.width * ((segment.end - segment.start) / self.duration);
        UIView *marker = [[UIView alloc] initWithFrame:CGRectMake(x, 0, MAX(width, 2), overlay.bounds.size.height)];
        marker.backgroundColor = BPSponsorCategoryColor(segment.category);
        [overlay addSubview:marker];
    }
}

@end

NSString *BPSponsorCategoryName(NSString *category) {
    NSDictionary *names = @{
        @"sponsor": @"赞助片段", @"selfpromo": @"自我推广", @"interaction": @"三连提醒",
        @"poi": @"精彩时刻", @"intro": @"片头", @"outro": @"片尾",
        @"preview": @"预告", @"filler": @"闲聊", @"music_offtopic": @"非音乐部分",
    };
    return names[category] ?: @"广告片段";
}

UIColor *BPSponsorCategoryColor(NSString *category) {
    NSDictionary *colors = @{
        @"sponsor": @"00d400", @"selfpromo": @"ffff00", @"interaction": @"cc00ff",
        @"intro": @"00ffff", @"outro": @"0202ed", @"preview": @"008fd6",
        @"music_offtopic": @"ff9900", @"filler": @"7300ff", @"poi": @"ff1684",
    };
    NSString *hex = colors[category] ?: @"00d400";
    unsigned int value = 0;
    [[NSScanner scannerWithString:hex] scanHexInt:&value];
    return [UIColor colorWithRed:((value >> 16) & 0xff) / 255.0
                           green:((value >> 8) & 0xff) / 255.0
                            blue:(value & 0xff) / 255.0
                           alpha:1.0];
}
