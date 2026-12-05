#import "BPSponsorBlock.h"
#import "BPPreferences.h"
#import <objc/message.h>

static id BPActiveSeekService = nil;
static id BPActiveSeekProxy = nil;

void BPSponsorSeekTo(double time) {
    id target = BPActiveSeekProxy ?: BPActiveSeekService;
    if (!target) return;
    SEL selector = NSSelectorFromString(@"seekTo:");
    if ([target respondsToSelector:selector]) {
        void (*function)(id, SEL, double) = (void (*)(id, SEL, double))objc_msgSend;
        function(target, selector, time);
    }
}

static NSString *BPFindBVID(id object, NSMutableSet *visited, NSInteger depth) {
    if (!object || depth > 5) return nil;
    if ([object isKindOfClass:[NSString class]]) {
        NSString *string = (NSString *)object;
        return [string hasPrefix:@"BV"] && string.length >= 12 ? string : nil;
    }
    if ([object isKindOfClass:[NSDictionary class]]) {
        for (id key in (NSDictionary *)object) {
            NSString *keyString = [key description];
            id value = ((NSDictionary *)object)[key];
            if ([keyString.lowercaseString containsString:@"bvid"] && [value isKindOfClass:[NSString class]]) {
                return value;
            }
            NSString *found = BPFindBVID(value, visited, depth + 1);
            if (found) return found;
        }
        return nil;
    }
    if ([object isKindOfClass:[NSArray class]]) {
        for (id value in (NSArray *)object) {
            NSString *found = BPFindBVID(value, visited, depth + 1);
            if (found) return found;
        }
        return nil;
    }

    NSString *address = [NSString stringWithFormat:@"%p", object];
    if ([visited containsObject:address]) return nil;
    [visited addObject:address];

    for (NSString *key in @[@"bvid", @"bvidStr", @"videoInfo", @"playConfig", @"parms", @"context"]) {
        @try {
            id value = [object valueForKey:key];
            NSString *found = BPFindBVID(value, visited, depth + 1);
            if (found) return found;
        } @catch (NSException *e) {
            (void)e;
        }
    }
    return nil;
}

static void BPUpdateSponsorTime(id seekbar, double time) {
    double duration = 0;
    @try {
        duration = [[seekbar valueForKey:@"duration"] doubleValue];
    } @catch (NSException *e) {
        (void)e;
    }
    [[BPSponsorBlock shared] handleTime:time duration:duration];
}

%hook BBUperGetVideoDetailApi
- (void)setVideoID:(long long)videoID {
    %orig;
    (void)videoID;
}
%end

%hook BBResolverUGCParsModel
- (void)setBvid:(NSString *)bvid {
    %orig;
    if ([bvid isKindOfClass:[NSString class]] && [bvid hasPrefix:@"BV"]) {
        [[BPSponsorBlock shared] setBVID:bvid];
    }
}
%end

%hook BBResolverPGCParsModel
- (void)setBvid:(NSString *)bvid {
    %orig;
    if ([bvid isKindOfClass:[NSString class]] && [bvid hasPrefix:@"BV"]) {
        [[BPSponsorBlock shared] setBVID:bvid];
    }
}
%end

%hook BBResolverUniteParsModel
- (void)setBvid:(NSString *)bvid {
    %orig;
    if ([bvid isKindOfClass:[NSString class]] && [bvid hasPrefix:@"BV"]) {
        [[BPSponsorBlock shared] setBVID:bvid];
    }
}
%end

%hook BBVDPlayerFlowConfig
- (void)setBvid:(NSString *)bvid {
    %orig;
    if ([bvid isKindOfClass:[NSString class]] && [bvid hasPrefix:@"BV"]) {
        [[BPSponsorBlock shared] setBVID:bvid];
    }
}
%end

%hook BBPlayerSeekService
- (id)initWithContext:(id)context {
    self = %orig;
    BPActiveSeekService = self;
    return self;
}
%end

%hook BBPlayerPipeline
- (void)start {
    %orig;
    NSString *bvid = BPFindBVID(self, [NSMutableSet set], 0);
    if (bvid.length) [[BPSponsorBlock shared] setBVID:bvid];
}
%end

%hook BBPlayerSeekbarWidgetV2
- (void)setCurrentTime:(double)time {
    %orig;
    BPUpdateSponsorTime(self, time);
}
- (void)setDuration:(double)duration {
    %orig;
    [[BPSponsorBlock shared] refreshProgressView:[(id)self valueForKey:@"trackView"]];
}
- (void)setupSubviews {
    %orig;
    @try {
        id proxy = [(id)self valueForKey:@"seekProxy"];
        if (proxy) BPActiveSeekProxy = proxy;
    } @catch (NSException *e) {
        (void)e;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        [[BPSponsorBlock shared] refreshProgressView:[(id)self valueForKey:@"trackView"]];
    });
}
- (void)didAppear:(BOOL)animated {
    %orig;
    @try {
        id proxy = [(id)self valueForKey:@"seekProxy"];
        if (proxy) BPActiveSeekProxy = proxy;
    } @catch (NSException *e) {
        (void)e;
    }
}
- (void)updateUI {
    %orig;
    double time = 0;
    @try {
        time = [[(id)self valueForKey:@"currentTime"] doubleValue];
    } @catch (NSException *e) {
        (void)e;
    }
    BPUpdateSponsorTime(self, time);
}
- (void)layoutSubviews {
    %orig;
    [[BPSponsorBlock shared] refreshProgressView:[(id)self valueForKey:@"trackView"]];
}
%end

%hook BBPlayerSeekbarWidget
- (void)setCurrentTime:(double)time {
    %orig;
    BPUpdateSponsorTime(self, time);
}
- (void)setDuration:(double)duration {
    %orig;
    [[BPSponsorBlock shared] refreshProgressView:[(id)self valueForKey:@"trackView"]];
}
- (void)setupSubviews {
    %orig;
    @try {
        id proxy = [(id)self valueForKey:@"seekProxy"];
        if (proxy) BPActiveSeekProxy = proxy;
    } @catch (NSException *e) {
        (void)e;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        [[BPSponsorBlock shared] refreshProgressView:[(id)self valueForKey:@"trackView"]];
    });
}
- (void)didAppear:(BOOL)animated {
    %orig;
    @try {
        id proxy = [(id)self valueForKey:@"seekProxy"];
        if (proxy) BPActiveSeekProxy = proxy;
    } @catch (NSException *e) {
        (void)e;
    }
}
- (void)updateUI {
    %orig;
    double time = 0;
    @try {
        time = [[(id)self valueForKey:@"currentTime"] doubleValue];
    } @catch (NSException *e) {
        (void)e;
    }
    BPUpdateSponsorTime(self, time);
}
- (void)layoutSubviews {
    %orig;
    [[BPSponsorBlock shared] refreshProgressView:[(id)self valueForKey:@"trackView"]];
}
%end
