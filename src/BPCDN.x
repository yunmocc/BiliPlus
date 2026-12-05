#import <objc/runtime.h>
#import <objc/message.h>
#import "BPCDN.h"
#import "BPPreferences.h"

static BOOL BPReorderingSegments = NO;
static NSArray *BPSortedBackupURLs(NSArray *urls);

static NSString *BPPrimaryHostForPreference(void) {
    NSString *preferred = BPString(BPKeyCDNPreferred) ?: @"auto";
    if ([preferred isEqualToString:@"ali"]) return @"upos-sz-mirrorali.bilivideo.com";
    if ([preferred isEqualToString:@"tencent"]) return @"upos-sz-mirrorcos.bilivideo.com";
    if ([preferred isEqualToString:@"huawei"]) return @"upos-sz-mirrorhw.bilivideo.com";
    if ([preferred isEqualToString:@"self"]) return @"cn-hbxy-cu-01-11.bilivideo.com";
    return nil;
}

static id BPRewriteCDNValue(id value) {
    NSString *host = BPPrimaryHostForPreference();
    if (!host.length || !value) return value;
    NSString *string = [value isKindOfClass:[NSURL class]] ? [(NSURL *)value absoluteString] : value;
    if (![string isKindOfClass:[NSString class]] || !string.length) return value;
    if ([string containsString:@"mcdn"] || [string containsString:@"szbdyd"]) return value;

    NSURLComponents *components = [NSURLComponents componentsWithString:string];
    if (!components.host.length) return value;
    if ([components.host isEqualToString:host]) return value;
    components.host = host;
    NSURL *rewritten = components.URL;
    if (!rewritten) return value;
    return [value isKindOfClass:[NSURL class]] ? rewritten : rewritten.absoluteString;
}

static NSInteger BPRankURLString(NSString *string) {
    if (!string.length) return 3;
    NSURL *url = [NSURL URLWithString:string];
    NSString *host = url.host.lowercaseString ?: @"";
    NSString *query = url.query.lowercaseString ?: @"";
    if ([query containsString:@"os=mcdn"] ||
        [host containsString:@"mcdn.bilivideo"] ||
        [host hasSuffix:@"szbdyd.com"] ||
        [host hasPrefix:@"pcdn."] ||
        [host containsString:@".pcdn."]) {
        return 3;
    }
    if ([host hasPrefix:@"cn-"] || [query containsString:@"os=bcache"]) return 0;
    if ([host containsString:@"upos-"] && [host containsString:@"mirror"]) return 1;
    return 2;
}

static void BPSetPrimaryURL(id segment, id value) {
    if (!segment || !value) return;
    Ivar ivar = class_getInstanceVariable([segment class], "_url");
    if (!ivar) return;
    object_setIvar(segment, ivar, value);
    objc_setAssociatedObject(segment, @selector(setUrl:), value, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void BPReorderSegment(id segment) {
    if (!segment || !BPBool(BPKeyCDNEnabled)) return;
    @try {
        id primary = [segment valueForKey:@"url"];
        NSArray *backups = [segment valueForKey:@"backupUrls"];
        id rewrittenPrimary = BPRewriteCDNValue(primary);
        if (rewrittenPrimary && ![rewrittenPrimary isEqual:primary]) {
            BPSetPrimaryURL(segment, rewrittenPrimary);
            primary = rewrittenPrimary;
            NSLog(@"[BiliPlus] CDN preferred host applied: %@", [primary isKindOfClass:[NSURL class]] ? [(NSURL *)primary host] : primary);
        }
        NSMutableArray *candidates = [NSMutableArray array];
        if (primary) [candidates addObject:primary];
        if ([backups isKindOfClass:[NSArray class]]) [candidates addObjectsFromArray:backups];

        NSMutableArray *unique = [NSMutableArray array];
        NSMutableSet *seen = [NSMutableSet set];
        for (id value in candidates) {
            NSString *string = [value isKindOfClass:[NSURL class]] ? [(NSURL *)value absoluteString] : value;
            if (![string isKindOfClass:[NSString class]] || !string.length) continue;
            if ([seen containsObject:string]) continue;
            [seen addObject:string];
            [unique addObject:value];
        }
        if (unique.count < 2) return;

        NSArray *sorted = BPSortedBackupURLs(unique);

        id best = sorted.firstObject;
        NSString *bestString = [best isKindOfClass:[NSURL class]] ? [(NSURL *)best absoluteString] : best;
        NSString *primaryString = [primary isKindOfClass:[NSURL class]] ? [(NSURL *)primary absoluteString] : primary;
        BPReorderingSegments = YES;
        if (![bestString isEqualToString:primaryString]) {
            BPSetPrimaryURL(segment, best);
        }
        NSMutableArray *newBackups = [sorted mutableCopy];
        [newBackups removeObject:best];
        [segment setValue:newBackups forKey:@"backupUrls"];
        BPReorderingSegments = NO;
    } @catch (NSException *e) {
        BPReorderingSegments = NO;
        NSLog(@"[BiliPlus] CDN reorder failed: %@", e);
    }
}

static NSArray *BPSortedBackupURLs(NSArray *urls) {
    if (![urls isKindOfClass:[NSArray class]] || urls.count < 2) return urls;
    NSString *preferred = BPPrimaryHostForPreference();
    NSMutableArray *unique = [NSMutableArray array];
    NSMutableSet *seen = [NSMutableSet set];
    for (id value in urls) {
        NSString *string = [value isKindOfClass:[NSURL class]] ? [(NSURL *)value absoluteString] : value;
        if (![string isKindOfClass:[NSString class]] || !string.length) continue;
        if ([seen containsObject:string]) continue;
        [seen addObject:string];
        [unique addObject:value];
    }
    return [unique sortedArrayUsingComparator:^NSComparisonResult(id a, id b) {
        NSString *sa = [a isKindOfClass:[NSURL class]] ? [(NSURL *)a absoluteString] : a;
        NSString *sb = [b isKindOfClass:[NSURL class]] ? [(NSURL *)b absoluteString] : b;
        NSString *ha = [NSURL URLWithString:sa].host.lowercaseString ?: @"";
        NSString *hb = [NSURL URLWithString:sb].host.lowercaseString ?: @"";
        if (preferred.length) {
            BOOL pa = [ha isEqualToString:preferred];
            BOOL pb = [hb isEqualToString:preferred];
            if (pa != pb) return pa ? NSOrderedAscending : NSOrderedDescending;
        }
        NSInteger ra = BPRankURLString(sa);
        NSInteger rb = BPRankURLString(sb);
        if (ra != rb) return ra < rb ? NSOrderedAscending : NSOrderedDescending;
        return NSOrderedSame;
    }];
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
    BPProcessStreams(streams);
    BPProcessStreams([(id)self valueForKey:@"dashVideoStreams"]);
    BPProcessStreams([(id)self valueForKey:@"dashAudioStreams"]);
    BPProcessStreams([(id)self valueForKey:@"streams"]);
}
%end

%hook IJKMediaAssetStreamSegment
- (id)url {
    id value = %orig;
    if (!BPBool(BPKeyCDNEnabled)) return value;
    return BPRewriteCDNValue(value);
}
- (NSArray *)backupUrls {
    NSArray *urls = %orig;
    if (!BPBool(BPKeyCDNEnabled)) return urls;
    return BPSortedBackupURLs(urls);
}
- (void)setBackupUrls:(NSArray *)urls {
    %orig;
    if (!BPReorderingSegments) BPReorderSegment(self);
}
%end

%hook UIWindow
- (void)makeKeyAndVisible {
    %orig;
    BPAttachGesture(self);
}
%end
