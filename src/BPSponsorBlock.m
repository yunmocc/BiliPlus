#import "BPSponsorBlock.h"
#import "BPPreferences.h"
#import "BPCDN.h"
#import <objc/message.h>
#import <CommonCrypto/CommonDigest.h>
#import <stdint.h>

typedef struct __attribute__((packed)) {
    char bvid[12];
    float start;
    float end;
    uint8_t category;
} BPSponsorIndexRecord;

typedef struct {
    uint32_t magic;
    uint32_t version;
    uint32_t count;
} BPSponsorIndexHeader;

extern const unsigned char BPSponsorIndexStart[];
extern const unsigned char BPSponsorIndexEnd[];

static NSString *BPSponsorCategoryForCode(uint8_t code) {
    switch (code) {
        case 0: return @"sponsor";
        case 1: return @"selfpromo";
        case 2: return @"interaction";
        case 3: return @"intro";
        case 4: return @"outro";
        case 5: return @"preview";
        case 6: return @"music_offtopic";
        case 7: return @"filler";
        case 8: return @"poi";
        case 9: return @"padding";
        default: return @"sponsor";
    }
}

static BOOL BPSponsorCategoryEnabled(NSString *category) {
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
        @"padding": @"sb.cat.padding",
    };
    NSString *key = map[category];
    return key.length ? BPBool(key) : YES;
}

static NSArray<BPSponsorSegment *> *BPSponsorLocalSegments(NSString *bvid) {
    if (bvid.length != 12) return @[];
    const unsigned char *start = BPSponsorIndexStart;
    size_t total = (size_t)((uintptr_t)BPSponsorIndexEnd - (uintptr_t)BPSponsorIndexStart);
    if (total < sizeof(BPSponsorIndexHeader) + sizeof(BPSponsorIndexRecord)) return @[];

    BPSponsorIndexHeader header;
    memcpy(&header, start, sizeof(header));
    if (header.magic != 0x49535042 || header.version != 1 || header.count == 0) return @[];
    if (sizeof(header) + (size_t)header.count * sizeof(BPSponsorIndexRecord) > total) return @[];

    const unsigned char *base = start + sizeof(header);
    char key[12];
    memcpy(key, bvid.UTF8String, 12);

    size_t low = 0;
    size_t high = header.count;
    while (low < high) {
        size_t mid = (low + high) / 2;
        BPSponsorIndexRecord record;
        memcpy(&record, base + mid * sizeof(record), sizeof(record));
        int cmp = memcmp(record.bvid, key, 12);
        if (cmp < 0) low = mid + 1;
        else high = mid;
    }

    NSMutableArray *result = [NSMutableArray array];
    for (size_t i = low; i < header.count; i++) {
        BPSponsorIndexRecord record;
        memcpy(&record, base + i * sizeof(record), sizeof(record));
        if (memcmp(record.bvid, key, 12) != 0) break;
        if (record.end <= record.start) continue;
        NSString *category = BPSponsorCategoryForCode(record.category);
        if (!BPSponsorCategoryEnabled(category)) continue;
        BPSponsorSegment *segment = [BPSponsorSegment new];
        segment.start = record.start;
        segment.end = record.end;
        segment.category = category;
        [result addObject:segment];
    }
    return result;
}

static NSString *BPSponsorBVIDHashPrefix(NSString *bvid) {
    NSData *data = [bvid dataUsingEncoding:NSUTF8StringEncoding];
    if (!data.length) return nil;
    unsigned char digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes, (CC_LONG)data.length, digest);
    for (int i = 1; i < 5000; i++) {
        CC_SHA256(digest, CC_SHA256_DIGEST_LENGTH, digest);
    }
    NSMutableString *hex = [NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH * 2];
    for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; i++) {
        [hex appendFormat:@"%02x", digest[i]];
    }
    return [hex substringToIndex:4];
}

static NSString *BPSponsorServer(void) {
    NSString *base = BPString(BPKeySBServer) ?: @"https://bsbsb.top/api";
    while ([base hasSuffix:@"/"] && base.length > 1) {
        base = [base substringToIndex:base.length - 1];
    }
    return base;
}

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

    NSArray *local = BPSponsorLocalSegments(bvid);
    self.segments = local;
    NSLog(@"[BiliPlus] SponsorBlock local segments: %lu for %@", (unsigned long)local.count, bvid);
    dispatch_async(dispatch_get_main_queue(), ^{
        [self refreshProgressView:self.trackView];
    });

    NSString *server = BPSponsorServer();
    if (![server containsString:@"bsbsb"]) {
        [self fetchSegments];
    }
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
        @"padding": @"sb.cat.padding",
    };
    for (NSString *category in map) {
        if (BPBool(map[category])) [categories addObject:category];
    }
    return [categories componentsJoinedByString:@","];
}

- (void)fetchSegments {
    if (!BPBool(BPKeySBEnabled) || !self.bvid.length) return;
    NSString *base = BPSponsorServer();
    NSString *hash = BPSponsorBVIDHashPrefix(self.bvid);
    if (!hash.length) return;
    NSString *urlString = [NSString stringWithFormat:@"%@/skipSegments/%@", base, hash];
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
        if ([json isKindOfClass:[NSArray class]]) {
            NSArray *array = json;
            for (id item in array) {
                if (![item isKindOfClass:[NSDictionary class]]) continue;
                NSDictionary *video = item;
                if ([video[@"segments"] isKindOfClass:[NSArray class]]) {
                    NSString *videoID = video[@"videoID"];
                    if (!videoID.length || [videoID isEqualToString:self.bvid]) {
                        rawSegments = video[@"segments"];
                        break;
                    }
                }
            }
            if (!rawSegments) rawSegments = array;
        } else if ([json isKindOfClass:[NSDictionary class]]) {
            rawSegments = json[@"segments"];
        }
        if (![rawSegments isKindOfClass:[NSArray class]]) return;

        NSMutableArray *parsed = [NSMutableArray arrayWithArray:self.segments];
        NSMutableSet *seen = [NSMutableSet set];
        for (BPSponsorSegment *segment in parsed) {
            [seen addObject:[NSString stringWithFormat:@"%@-%.1f-%.1f", segment.category, segment.start, segment.end]];
        }
        for (NSDictionary *dict in rawSegments) {
            if (![dict isKindOfClass:[NSDictionary class]]) continue;
            NSArray *range = dict[@"segment"];
            if (![range isKindOfClass:[NSArray class]] || range.count < 2) continue;
            BPSponsorSegment *segment = [BPSponsorSegment new];
            segment.start = [range[0] doubleValue];
            segment.end = [range[1] doubleValue];
            segment.category = dict[@"category"] ?: @"sponsor";
            segment.UUID = dict[@"UUID"];
            if (segment.end <= segment.start) continue;
            NSString *key = [NSString stringWithFormat:@"%@-%.1f-%.1f", segment.category, segment.start, segment.end];
            if ([seen containsObject:key]) continue;
            [seen addObject:key];
            [parsed addObject:segment];
        }
        [parsed sortUsingComparator:^NSComparisonResult(BPSponsorSegment *a, BPSponsorSegment *b) {
            return a.start < b.start ? NSOrderedAscending : (a.start > b.start ? NSOrderedDescending : NSOrderedSame);
        }];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.segments = parsed;
            NSLog(@"[BiliPlus] SponsorBlock online segments: %lu", (unsigned long)parsed.count);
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
    [text appendFormat:@"数据源：内置离线库\n"];
    [text appendFormat:@"自定义服务器：%@\n", BPSponsorServer()];
    [text appendFormat:@"自动跳过：%@\n", BPBool(BPKeySBAutoSkip) ? @"开" : @"关"];
    [text appendFormat:@"显示按钮：%@\n", BPBool(BPKeySBShowButton) ? @"开" : @"关"];
    [text appendFormat:@"\n官方在线服务已于 2026-12-05 停止，离线库为 2026-12-04 快照。\n数据来源：BilibiliSponsorBlock 社区（GPL-3.0）"];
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
        @"padding": @"填充/黑屏",
    };
    return names[category] ?: @"广告片段";
}

UIColor *BPSponsorCategoryColor(NSString *category) {
    NSDictionary *colors = @{
        @"sponsor": @"00d400", @"selfpromo": @"ffff00", @"interaction": @"cc00ff",
        @"intro": @"00ffff", @"outro": @"0202ed", @"preview": @"008fd6",
        @"music_offtopic": @"ff9900", @"filler": @"7300ff", @"poi": @"ff1684",
        @"padding": @"000000",
    };
    NSString *hex = colors[category] ?: @"00d400";
    unsigned int value = 0;
    [[NSScanner scannerWithString:hex] scanHexInt:&value];
    return [UIColor colorWithRed:((value >> 16) & 0xff) / 255.0
                           green:((value >> 8) & 0xff) / 255.0
                            blue:(value & 0xff) / 255.0
                           alpha:1.0];
}
