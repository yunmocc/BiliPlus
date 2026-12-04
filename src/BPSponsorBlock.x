#import "BPSponsorBlock.h"
#import "BPPreferences.h"
#import <objc/message.h>

static id BPActiveSeekService = nil;

void BPSponsorSeekTo(double time) {
    if (!BPActiveSeekService) return;
    SEL selector = NSSelectorFromString(@"seekTo:");
    if ([BPActiveSeekService respondsToSelector:selector]) {
        void (*function)(id, SEL, double) = (void (*)(id, SEL, double))objc_msgSend;
        function(BPActiveSeekService, selector, time);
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
- (void)setVideoID:(NSString *)videoID {
    %orig;
    if ([videoID isKindOfClass:[NSString class]] && [videoID hasPrefix:@"BV"]) {
        [[BPSponsorBlock shared] setBVID:videoID];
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
    dispatch_async(dispatch_get_main_queue(), ^{
        [[BPSponsorBlock shared] refreshProgressView:[(id)self valueForKey:@"trackView"]];
    });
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
