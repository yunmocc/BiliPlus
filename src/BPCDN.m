#import "BPCDN.h"
#import "BPPreferences.h"
#import <CoreFoundation/CoreFoundation.h>

static NSString *BPURLString(id value) {
    if ([value isKindOfClass:[NSURL class]]) return [(NSURL *)value absoluteString];
    if ([value isKindOfClass:[NSString class]]) return value;
    return nil;
}

static NSString *BPSegmentURL(id segment) {
    @try {
        NSString *url = BPURLString([segment valueForKey:@"url"]);
        if (url.length) return url;
        NSArray *backups = [segment valueForKey:@"backupUrls"];
        for (id value in backups) {
            NSString *s = BPURLString(value);
            if (s.length) return s;
        }
    } @catch (NSException *e) {
        (void)e;
    }
    return nil;
}

static NSString *BPHostFromURLString(NSString *string) {
    if (!string.length) return nil;
    NSURL *url = [NSURL URLWithString:string];
    return url.host.lowercaseString;
}

static NSArray<NSString *> *BPAllSegmentURLs(NSArray *streams) {
    NSMutableArray *urls = [NSMutableArray array];
    NSMutableSet *hosts = [NSMutableSet set];
    if (![streams isKindOfClass:[NSArray class]]) return urls;
    for (id stream in streams) {
        @try {
            NSArray *segments = [stream valueForKey:@"segments"];
            for (id segment in segments) {
                NSMutableArray *candidates = [NSMutableArray array];
                NSString *primary = BPSegmentURL(segment);
                if (primary.length) [candidates addObject:primary];
                NSArray *backups = [segment valueForKey:@"backupUrls"];
                for (id value in backups) {
                    NSString *string = BPURLString(value);
                    if (string.length) [candidates addObject:string];
                }
                for (NSString *string in candidates) {
                    NSString *host = BPHostFromURLString(string);
                    if (!host.length || [hosts containsObject:host]) continue;
                    [hosts addObject:host];
                    [urls addObject:string];
                    if (urls.count >= 24) return urls;
                }
            }
        } @catch (NSException *e) {
            (void)e;
        }
    }
    return urls;
}

@implementation BPMediaRegistry

+ (instancetype)shared {
    static BPMediaRegistry *registry;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        registry = [BPMediaRegistry new];
    });
    return registry;
}

- (void)capturePlayerItem:(id)item {
    if (!item) return;
    @try {
        NSArray *videos = [item valueForKey:@"dashVideoStreams"];
        NSArray *audios = [item valueForKey:@"dashAudioStreams"];
        if (!videos.count) videos = [item valueForKey:@"streams"];

        id videoStream = videos.firstObject;
        id audioStream = audios.firstObject;
        id videoSegment = [[videoStream valueForKey:@"segments"] firstObject];
        id audioSegment = [[audioStream valueForKey:@"segments"] firstObject];

        NSString *videoURL = BPSegmentURL(videoSegment);
        NSString *audioURL = BPSegmentURL(audioSegment);
        if (videoURL.length) {
            self.videoURL = videoURL;
            self.videoHost = BPHostFromURLString(videoURL);
        }
        if (audioURL.length) {
            self.audioURL = audioURL;
            self.audioHost = BPHostFromURLString(audioURL);
        }
        NSArray *videoURLs = BPAllSegmentURLs(videos);
        NSArray *audioURLs = BPAllSegmentURLs(audios);
        if (!videoURLs.count) videoURLs = BPAllSegmentURLs([item valueForKey:@"streams"]);
        if (videoURLs.count) self.videoURLs = videoURLs;
        if (audioURLs.count) self.audioURLs = audioURLs;
    } @catch (NSException *e) {
        (void)e;
    }
}

- (NSString *)infoText {
    NSMutableString *text = [NSMutableString string];
    [text appendFormat:@"视频 CDN：%@\n", self.videoHost ?: @"未知"];
    [text appendFormat:@"音频 CDN：%@\n", self.audioHost ?: @"未知"];
    if (self.bvid.length) [text appendFormat:@"BVID：%@\n", self.bvid];
    if (self.videoURL.length) [text appendFormat:@"\n视频地址：\n%@\n", self.videoURL];
    if (self.audioURL.length) [text appendFormat:@"\n音频地址：\n%@\n", self.audioURL];
    return text;
}

@end

UIViewController *BPTopViewController(void) {
    UIWindow *window = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)scene).windows) {
            if (w.isKeyWindow) { window = w; break; }
        }
        if (window) break;
    }
    UIViewController *root = window.rootViewController;
    while (root.presentedViewController) root = root.presentedViewController;
    if ([root isKindOfClass:[UINavigationController class]]) {
        return ((UINavigationController *)root).topViewController ?: root;
    }
    if ([root isKindOfClass:[UITabBarController class]]) {
        return ((UITabBarController *)root).selectedViewController ?: root;
    }
    return root;
}

static BOOL BPCurrentPageIsLive(void) {
    UIViewController *top = BPTopViewController();
    while (top) {
        NSString *name = NSStringFromClass(top.class);
        if ([name containsString:@"LiveRoom"] || [name containsString:@"BBLive"]) return YES;
        top = top.presentedViewController;
    }
    return NO;
}

void BPShowPlaybackInfo(void) {
    UIViewController *top = BPTopViewController();
    if (!top) return;
    NSString *message = [[BPMediaRegistry shared] infoText];
    if (BPCurrentPageIsLive()) {
        message = [@"当前为直播：直播使用独立 CDN，不受“优先 CDN”影响。\n下面是最近一次点播记录的地址：\n\n" stringByAppendingString:message ?: @""];
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"播放信息"
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
    [top presentViewController:alert animated:YES completion:nil];
}

void BPRunCDNSpeedTest(void) {
    BPMediaRegistry *registry = [BPMediaRegistry shared];
    NSMutableArray<NSString *> *urls = [NSMutableArray array];
    if (registry.videoURL.length) [urls addObject:registry.videoURL];
    if (registry.audioURL.length) [urls addObject:registry.audioURL];
    [urls addObjectsFromArray:registry.videoURLs ?: @[]];
    [urls addObjectsFromArray:registry.audioURLs ?: @[]];

    NSMutableDictionary<NSString *, NSString *> *hostURLs = [NSMutableDictionary dictionary];
    NSMutableSet *seen = [NSMutableSet set];
    for (NSString *string in urls) {
        if (![string isKindOfClass:[NSString class]] || !string.length) continue;
        if ([seen containsObject:string]) continue;
        [seen addObject:string];
        NSURL *url = [NSURL URLWithString:string];
        NSString *host = url.host.lowercaseString;
        if (host.length && !hostURLs[host]) hostURLs[host] = string;
    }

    UIViewController *top = BPTopViewController();
    if (BPCurrentPageIsLive()) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"CDN 测速"
                                                                       message:@"当前是直播页面。直播使用独立 CDN，不参与点播优选，请打开一个普通视频后再测速。"
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
        if (top) [top presentViewController:alert animated:YES completion:nil];
        return;
    }
    if (!hostURLs.count) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"CDN 测速"
                                                                       message:@"请先播放一个视频，再运行测速。"
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
        if (top) [top presentViewController:alert animated:YES completion:nil];
        return;
    }

    UIAlertController *loading = [UIAlertController alertControllerWithTitle:@"CDN 测速"
                                                                     message:@"正在下载 1MB 测试数据…"
                                                              preferredStyle:UIAlertControllerStyleAlert];
    if (top) [top presentViewController:loading animated:YES completion:nil];

    dispatch_group_t group = dispatch_group_create();
    NSMutableArray<NSDictionary *> *results = [NSMutableArray array];
    NSLock *lock = [NSLock new];

    for (NSString *host in hostURLs) {
        dispatch_group_enter(group);
        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:hostURLs[host]]];
        request.HTTPMethod = @"GET";
        [request setValue:@"bytes=0-1048575" forHTTPHeaderField:@"Range"];
        [request setValue:@"identity" forHTTPHeaderField:@"Accept-Encoding"];
        request.timeoutInterval = 10.0;
        CFAbsoluteTime start = CFAbsoluteTimeGetCurrent();
        NSURLSessionDataTask *task = [NSURLSession.sharedSession dataTaskWithRequest:request
                                                                  completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            CFAbsoluteTime cost = CFAbsoluteTimeGetCurrent() - start;
            NSDictionary *result;
            if (error || data.length == 0) {
                result = @{@"host": host, @"speed": @0, @"bytes": @0, @"ok": @NO};
            } else {
                double speed = (data.length / 1024.0 / 1024.0) / MAX(cost, 0.001);
                result = @{@"host": host, @"speed": @(speed), @"bytes": @(data.length), @"ok": @YES};
            }
            [lock lock];
            [results addObject:result];
            [lock unlock];
            dispatch_group_leave(group);
        }];
        [task resume];
    }

    dispatch_group_notify(group, dispatch_get_main_queue(), ^{
        [loading dismissViewControllerAnimated:YES completion:^{
            UIViewController *currentVC = BPTopViewController();
            if (!currentVC) return;
            NSArray *sorted = [results sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
                return [b[@"speed"] compare:a[@"speed"]];
            }];
            NSMutableArray<NSString *> *lines = [NSMutableArray array];
            for (NSDictionary *result in sorted) {
                if ([result[@"ok"] boolValue]) {
                    [lines addObject:[NSString stringWithFormat:@"%@  %.2f MB/s  %luKB",
                                      result[@"host"],
                                      [result[@"speed"] doubleValue],
                                      (unsigned long)([result[@"bytes"] unsignedIntegerValue] / 1024)]];
                } else {
                    [lines addObject:[NSString stringWithFormat:@"%@  连接失败", result[@"host"]]];
                }
            }
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"CDN 下载测速"
                                                                           message:[lines componentsJoinedByString:@"\n"]
                                                                    preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
            [currentVC presentViewController:alert animated:YES completion:nil];
        }];
    });
}
