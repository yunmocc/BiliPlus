#import <objc/runtime.h>
#import <objc/message.h>
#import "BPCDN.h"
#import "BPPreferences.h"

static BOOL BPReorderingSegments = NO;
static const void *BPPreferredBackupMarker = &BPPreferredBackupMarker;

static NSString *BPPrimaryHostForPreference(void) {
    static NSString *cachedHost = nil;
    static CFAbsoluteTime cachedAt = 0;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    if (now - cachedAt > 2.0) {
        cachedAt = now;
        NSString *preferred = BPString(BPKeyCDNPreferred) ?: @"auto";
        if ([preferred isEqualToString:@"ali"]) cachedHost = @"upos-sz-mirrorali.bilivideo.com";
        else if ([preferred isEqualToString:@"tencent"]) cachedHost = @"upos-sz-mirrorcos.bilivideo.com";
        else if ([preferred isEqualToString:@"huawei"]) cachedHost = @"upos-sz-mirrorhw.bilivideo.com";
        else if ([preferred isEqualToString:@"self"]) cachedHost = @"cn-hbxy-cu-01-11.bilivideo.com";
        else cachedHost = nil;
    }
    return cachedHost;
}

static BOOL BPCDNEnabledCached(void) {
    static BOOL cached = YES;
    static CFAbsoluteTime cachedAt = 0;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    if (now - cachedAt > 2.0) {
        cachedAt = now;
        cached = BPBool(BPKeyCDNEnabled);
    }
    return cached;
}

static BOOL BPCDNForceCached(void) {
    static BOOL cached = NO;
    static CFAbsoluteTime cachedAt = 0;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    if (now - cachedAt > 2.0) {
        cachedAt = now;
        cached = BPBool(BPKeyCDNForce);
    }
    return cached;
}

static NSString *BPURLStringValue(id value) {
    if ([value isKindOfClass:[NSURL class]]) return [(NSURL *)value absoluteString];
    return [value isKindOfClass:[NSString class]] ? value : nil;
}

static NSString *BPURLHostOfValue(id value) {
    NSString *string = BPURLStringValue(value);
    if (!string.length) return nil;
    return [NSURL URLWithString:string].host.lowercaseString;
}

static BOOL BPURLIsVOD(id value) {
    NSString *string = BPURLStringValue(value);
    if (!string.length) return NO;
    if (![string containsString:@"/upgcxcode/"]) return NO;
    NSString *lower = string.lowercaseString;
    if ([lower containsString:@"live-bvc"] ||
        [lower containsString:@"livecdn"] ||
        [lower containsString:@"pull-"] ||
        [lower containsString:@"gotcha"] ||
        [lower containsString:@"/live/"]) {
        return NO;
    }
    return YES;
}

static BOOL BPLiveContextActive(void) {
    static BOOL cached = NO;
    static CFAbsoluteTime cachedAt = 0;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    if (now - cachedAt < 0.5) return cached;
    cachedAt = now;
    cached = NO;
    UIViewController *top = BPTopViewController();
    while (top) {
        NSString *name = NSStringFromClass(top.class);
        if ([name containsString:@"LiveRoom"] || [name containsString:@"BBLive"]) {
            cached = YES;
            break;
        }
        top = top.presentedViewController;
    }
    return cached;
}

static BOOL BPSegmentHasPreferredBackup(id segment) {
    NSString *preferred = BPPrimaryHostForPreference();
    if (!preferred.length) return NO;
    NSDictionary *cached = objc_getAssociatedObject(segment, BPPreferredBackupMarker);
    if ([cached[@"host"] isEqualToString:preferred]) {
        return [cached[@"available"] boolValue];
    }
    BOOL available = NO;
    @try {
        NSArray *backups = [segment valueForKey:@"backupUrls"];
        for (id value in backups) {
            if ([BPURLHostOfValue(value) isEqualToString:preferred]) {
                available = YES;
                break;
            }
        }
    } @catch (NSException *e) {
        (void)e;
    }
    objc_setAssociatedObject(segment, BPPreferredBackupMarker,
                             @{@"host": preferred, @"available": @(available)},
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return available;
}

static id BPRewriteCDNValue(id value) {
    NSString *host = BPPrimaryHostForPreference();
    if (!host.length || !value) return value;
    NSString *string = BPURLStringValue(value);
    if (!string.length) return value;
    if (!BPURLIsVOD(value)) return value;
    if ([string containsString:@"mcdn"] || [string containsString:@"szbdyd"]) return value;

    NSURLComponents *components = [NSURLComponents componentsWithString:string];
    if (!components.host.length) return value;
    if ([components.host isEqualToString:host]) return value;
    components.host = host;
    NSURL *rewritten = components.URL;
    if (!rewritten) return value;
    return [value isKindOfClass:[NSURL class]] ? rewritten : rewritten.absoluteString;
}

static void BPSetPrimaryURL(id segment, id value) {
    if (!segment || !value) return;
    Ivar ivar = class_getInstanceVariable([segment class], "_url");
    if (!ivar) return;
    object_setIvar(segment, ivar, value);
    objc_setAssociatedObject(segment, @selector(setUrl:), value, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static NSArray *BPSortedBackupURLs(NSArray *urls) {
    if (![urls isKindOfClass:[NSArray class]] || urls.count < 2) return urls;
    if (!BPCDNEnabledCached() || BPLiveContextActive()) return urls;
    NSString *preferred = BPPrimaryHostForPreference();
    if (!preferred.length) return urls;

    NSMutableArray *preferredURLs = [NSMutableArray array];
    NSMutableArray *others = [NSMutableArray array];
    NSMutableSet *seen = [NSMutableSet set];
    for (id value in urls) {
        NSString *string = BPURLStringValue(value);
        if (!string.length || [seen containsObject:string]) continue;
        [seen addObject:string];
        if ([BPURLHostOfValue(value) isEqualToString:preferred]) {
            [preferredURLs addObject:value];
        } else {
            [others addObject:value];
        }
    }
    if (!preferredURLs.count) return urls;
    return [preferredURLs arrayByAddingObjectsFromArray:others];
}

static void BPReorderSegment(id segment) {
    if (!segment || !BPCDNEnabledCached() || BPLiveContextActive()) return;
    NSString *preferred = BPPrimaryHostForPreference();
    if (!preferred.length) return;
    @try {
        id primary = [segment valueForKey:@"url"];
        NSArray *backups = [segment valueForKey:@"backupUrls"];
        NSMutableArray *candidates = [NSMutableArray array];
        if (primary) [candidates addObject:primary];
        if ([backups isKindOfClass:[NSArray class]]) [candidates addObjectsFromArray:backups];

        id best = nil;
        for (id value in candidates) {
            if ([BPURLHostOfValue(value) isEqualToString:preferred]) {
                best = value;
                break;
            }
        }
        if (!best) {
            if (!BPCDNForceCached()) return;
            id rewritten = BPRewriteCDNValue(primary);
            if (rewritten && ![BPURLStringValue(rewritten) isEqualToString:BPURLStringValue(primary)]) {
                BPSetPrimaryURL(segment, rewritten);
            }
            return;
        }
        if ([BPURLStringValue(best) isEqualToString:BPURLStringValue(primary)]) return;

        BPReorderingSegments = YES;
        BPSetPrimaryURL(segment, best);
        NSMutableArray *newBackups = [candidates mutableCopy];
        [newBackups removeObject:best];
        [segment setValue:newBackups forKey:@"backupUrls"];
        BPReorderingSegments = NO;
        NSLog(@"[BiliPlus] CDN preferred host applied: %@", preferred);
    } @catch (NSException *e) {
        BPReorderingSegments = NO;
        NSLog(@"[BiliPlus] CDN reorder failed: %@", e);
    }
}

static void BPProcessStreams(NSArray *streams) {
    if (![streams isKindOfClass:[NSArray class]]) return;
    for (id stream in streams) {
        @try {
            NSArray *segments = [stream valueForKey:@"segments"];
            for (id segment in segments) BPReorderSegment(segment);
        } @catch (NSException *e) {
            (void)e;
        }
    }
}

static void BPAttachGesture(UIWindow *window) {
    if (!window || objc_getAssociatedObject(window, @selector(BPShowPlaybackInfo))) return;
    UITapGestureRecognizer *gesture = [[UITapGestureRecognizer alloc] initWithTarget:[BPMediaRegistry shared]
                                                                             action:@selector(BPShowPlaybackInfo)];
    gesture.numberOfTouchesRequired = 3;
    gesture.numberOfTapsRequired = 2;
    [window addGestureRecognizer:gesture];
    objc_setAssociatedObject(window, @selector(BPShowPlaybackInfo), gesture, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@interface BPMediaRegistry (BPGesture)
- (void)BPShowPlaybackInfo;
@end

@implementation BPMediaRegistry (BPGesture)
- (void)BPShowPlaybackInfo {
    BPShowPlaybackInfo();
}
@end

%hook BBResolverMediaPlayerItem
- (void)addStreams:(NSArray *)streams {
    %orig;
    [[BPMediaRegistry shared] capturePlayerItem:self];
    NSMutableSet *processed = [NSMutableSet set];
    void (^process)(NSArray *) = ^(NSArray *array) {
        if (![array isKindOfClass:[NSArray class]] || !array.count) return;
        NSString *key = [NSString stringWithFormat:@"%p", array];
        if ([processed containsObject:key]) return;
        [processed addObject:key];
        BPProcessStreams(array);
    };
    process(streams);
    process([(id)self valueForKey:@"dashVideoStreams"]);
    process([(id)self valueForKey:@"dashAudioStreams"]);
    process([(id)self valueForKey:@"streams"]);
}
%end

%hook IJKMediaAssetStreamSegment
- (id)url {
    id value = %orig;
    if (!BPCDNEnabledCached() || BPLiveContextActive() || !BPURLIsVOD(value)) return value;
    NSString *preferred = BPPrimaryHostForPreference();
    if (!preferred.length) return value;
    if ([BPURLHostOfValue(value) isEqualToString:preferred]) return value;
    if (!BPCDNForceCached() && !BPSegmentHasPreferredBackup(self)) return value;
    return BPRewriteCDNValue(value);
}
- (NSArray *)backupUrls {
    NSArray *urls = %orig;
    if (!BPCDNEnabledCached()) return urls;
    return BPSortedBackupURLs(urls);
}
- (void)setBackupUrls:(NSArray *)urls {
    %orig;
    objc_setAssociatedObject(self, BPPreferredBackupMarker, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!BPReorderingSegments) BPReorderSegment(self);
}
%end

%hook UIWindow
- (void)makeKeyAndVisible {
    %orig;
    BPAttachGesture(self);
}
%end
