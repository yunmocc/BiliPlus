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

void BPShowPlaybackInfo(void) {
    UIViewController *top = BPTopViewController();
    if (!top) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"播放信息"
                                                                   message:[[BPMediaRegistry shared] infoText]
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
    [top presentViewController:alert animated:YES completion:nil];
}

void BPRunCDNSpeedTest(void) {
    NSArray<NSString *> *hosts = @[
        @"upos-sz-mirrorali.bilivideo.com",
        @"upos-sz-mirrorcos.bilivideo.com",
        @"upos-sz-mirrorhw.bilivideo.com",
        @"upos-sz-mirrorhwo1.bilivideo.com",
        @"upos-sz-mirror08c.bilivideo.com",
        @"cn-hbxy-cu-01-11.bilivideo.com",
    ];

    UIViewController *top = BPTopViewController();
    UIAlertController *loading = [UIAlertController alertControllerWithTitle:@"CDN 测速"
                                                                     message:@"正在下载 1MB 测试数据…"
                                                              preferredStyle:UIAlertControllerStyleAlert];
    if (top) [top presentViewController:loading animated:YES completion:nil];

    dispatch_group_t group = dispatch_group_create();
    NSMutableArray<NSString *> *results = [NSMutableArray array];
    NSLock *lock = [NSLock new];
    NSString *current = [BPMediaRegistry shared].videoURL;

    for (NSString *host in hosts) {
        dispatch_group_enter(group);
        NSString *testURL = nil;
        if (current.length) {
            NSURLComponents *components = [NSURLComponents componentsWithString:current];
            components.host = host;
            testURL = components.URL.absoluteString;
        }
        if (!testURL.length) testURL = [NSString stringWithFormat:@"https://%@/", host];

        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:testURL]];
        request.HTTPMethod = @"GET";
        [request setValue:@"bytes=0-1048575" forHTTPHeaderField:@"Range"];
        request.timeoutInterval = 8.0;
        CFAbsoluteTime start = CFAbsoluteTimeGetCurrent();
        NSURLSessionDataTask *task = [NSURLSession.sharedSession dataTaskWithRequest:request
                                                                  completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            CFAbsoluteTime cost = CFAbsoluteTimeGetCurrent() - start;
            NSString *line;
            if (error || data.length == 0) {
                line = [NSString stringWithFormat:@"%@  失败  %.0fms", host, cost * 1000.0];
            } else {
                double speed = (data.length / 1024.0 / 1024.0) / MAX(cost, 0.001);
                line = [NSString stringWithFormat:@"%@  %.2f MB/s  %luKB", host, speed, (unsigned long)(data.length / 1024)];
            }
            [lock lock];
            [results addObject:line];
            [lock unlock];
            dispatch_group_leave(group);
        }];
        [task resume];
    }

    dispatch_group_notify(group, dispatch_get_main_queue(), ^{
        [loading dismissViewControllerAnimated:YES completion:^{
            UIViewController *currentVC = BPTopViewController();
            if (!currentVC) return;
            NSArray *sorted = [results sortedArrayUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
                return [a compare:b];
            }];
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"CDN 下载测速"
                                                                           message:[sorted componentsJoinedByString:@"\n"]
                                                                    preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
            [currentVC presentViewController:alert animated:YES completion:nil];
        }];
    });
}
