#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "BPPreferences.h"

static NSSet<NSString *> *BPLiveHiddenTitles(void) {
    NSMutableSet *titles = [NSMutableSet set];
    if (BPBool(BPKeyLiveRecommend)) [titles addObjectsFromArray:@[@"推荐", @"直播推荐"]];
    if (BPBool(BPKeyLiveShopping)) [titles addObjectsFromArray:@[@"购物", @"购物车", @"商品", @"小店", @"带货"]];
    if (BPBool(BPKeyLiveGift)) [titles addObjectsFromArray:@[@"礼物", @"送礼"]];
    if (BPBool(BPKeyLiveActivity)) [titles addObjectsFromArray:@[@"活动", @"活动中心"]];
    if (BPBool(BPKeyLiveTask)) [titles addObjectsFromArray:@[@"任务", @"背包", @"贵族"]];
    if (BPBool(BPKeyLiveRank)) [titles addObjectsFromArray:@[@"榜单", @"小时榜", @"人气榜", @"排行榜"]];
    if (BPBool(BPKeyLiveReserve)) [titles addObjectsFromArray:@[@"预约"]];
    if (BPBool(BPKeyLiveFans)) [titles addObjectsFromArray:@[@"粉丝团", @"粉丝"]];
    if (BPBool(BPKeyLiveGuard)) [titles addObjectsFromArray:@[@"舰长", @"提督", @"总督", @"大航海"]];
    if (BPBool(BPKeyLivePK)) [titles addObjectsFromArray:@[@"PK", @"连麦", @"连线"]];
    if (BPBool(BPKeyLiveWatchTogether)) [titles addObjectsFromArray:@[@"一起看", @"共同观看"]];
    if (BPBool(BPKeyLiveEmotion)) [titles addObjectsFromArray:@[@"表情"]];
    if (BPBool(BPKeyLiveDanmakuSetting)) [titles addObjectsFromArray:@[@"弹幕设置", @"弹幕"]];
    if (BPBool(BPKeyLiveLock)) [titles addObjectsFromArray:@[@"锁屏", @"锁定"]];
    if (BPBool(BPKeyLiveSchedule)) [titles addObjectsFromArray:@[@"赛程", @"互动", @"玩法"]];
    if (BPBool(BPKeyLiveNetworkTip)) [titles addObjectsFromArray:@[@"流量提醒", @"流量"]];
    if (BPBool(BPKeyLiveFollowCard)) [titles addObjectsFromArray:@[@"关注", @"已关注", @"关注卡"]];
    if (BPBool(BPKeyLiveRedPacket)) [titles addObjectsFromArray:@[@"红包"]];
    if (BPBool(BPKeyLiveFreeGift)) [titles addObjectsFromArray:@[@"免费礼物", @"礼物气泡"]];
    return titles;
}

static NSString *BPTextOfView(UIView *view) {
    if ([view isKindOfClass:[UILabel class]]) return ((UILabel *)view).text;
    if ([view isKindOfClass:[UIButton class]]) {
        UIButton *button = (UIButton *)view;
        NSString *title = [button titleForState:UIControlStateNormal];
        if (title.length) return title;
        return button.titleLabel.text;
    }
    NSString *label = view.accessibilityLabel;
    return label.length ? label : nil;
}

static void BPHideMatching(UIView *root, NSSet<NSString *> *titles) {
    if (!root || titles.count == 0) return;
    for (UIView *subview in [root.subviews copy]) {
        NSString *className = NSStringFromClass(subview.class);
        if ([className containsString:@"Danmaku"] ||
            [className containsString:@"Message"] ||
            [className containsString:@"Comment"] ||
            [className containsString:@"Chat"]) {
            continue;
        }
        NSString *text = BPTextOfView(subview);
        BOOL matched = NO;
        if (text.length) {
            for (NSString *title in titles) {
                if ([text isEqualToString:title] || [text containsString:title]) {
                    matched = YES;
                    break;
                }
            }
        }
        if (matched) {
            UIView *target = subview;
            if ([subview isKindOfClass:[UILabel class]] &&
                [subview.superview isKindOfClass:[UIButton class]]) {
                target = subview.superview;
            }
            target.hidden = YES;
            target.alpha = 0;
            continue;
        }
        BPHideMatching(subview, titles);
    }
}

static void BPHideLiveClassNames(UIView *root, NSSet<NSString *> *titles) {
    if (!root || titles.count == 0) return;
    for (UIView *subview in [root.subviews copy]) {
        NSString *className = NSStringFromClass(subview.class);
        if ([className containsString:@"Danmaku"] ||
            [className containsString:@"Message"] ||
            [className containsString:@"Comment"] ||
            [className containsString:@"Chat"]) {
            continue;
        }
        BOOL matched = NO;
        for (NSString *title in titles) {
            NSString *token = nil;
            if ([title isEqualToString:@"礼物"]) token = @"Gift";
            else if ([title isEqualToString:@"购物"] || [title isEqualToString:@"购物车"]) token = @"Shop";
            else if ([title isEqualToString:@"榜单"] || [title isEqualToString:@"小时榜"] || [title isEqualToString:@"人气榜"]) token = @"Rank";
            else if ([title isEqualToString:@"活动"]) token = @"Activity";
            else if ([title isEqualToString:@"任务"] || [title isEqualToString:@"背包"]) token = @"Task";
            else if ([title isEqualToString:@"预约"]) token = @"Appoint";
            else if ([title isEqualToString:@"粉丝团"]) token = @"Fans";
            else if ([title isEqualToString:@"舰长"] || [title isEqualToString:@"大航海"]) token = @"Guard";
            else if ([title isEqualToString:@"PK"] || [title isEqualToString:@"连麦"]) token = @"PK";
            else if ([title isEqualToString:@"一起看"]) token = @"Together";
            else if ([title isEqualToString:@"表情"]) token = @"Emotion";
            else if ([title isEqualToString:@"红包"]) token = @"RedPacket";
            if (token && [className containsString:token]) {
                if ([className containsString:@"Button"] ||
                    [className containsString:@"Entrance"] ||
                    [className containsString:@"Module"] ||
                    [className containsString:@"Bar"] ||
                    [className containsString:@"Item"] ||
                    [className containsString:@"Tag"] ||
                    [className containsString:@"Pendant"]) {
                    matched = YES;
                    break;
                }
            }
        }
        if (matched) {
            subview.hidden = YES;
            subview.alpha = 0;
            continue;
        }
        BPHideLiveClassNames(subview, titles);
    }
}

static void BPHideLiveRepeated(UIViewController *controller) {
    for (NSNumber *delay in @[@0.2, @0.8, @1.8, @3.0]) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay.doubleValue * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            NSSet *titles = BPLiveHiddenTitles();
            BPHideMatching(controller.view, titles);
            BPHideLiveClassNames(controller.view, titles);
        });
    }
}

static NSSet<NSString *> *BPMineHiddenTitles(void) {
    NSMutableSet *titles = [NSMutableSet set];
    if (BPBool(BPKeyMineCreator)) [titles addObject:@"创作中心"];
    if (BPBool(BPKeyMineUpload)) [titles addObject:@"投稿"];
    if (BPBool(BPKeyMineCreatorHome)) [titles addObject:@"创作首页"];
    if (BPBool(BPKeyMineRecommendService)) [titles addObject:@"推荐服务"];
    if (BPBool(BPKeyMineActivity)) [titles addObject:@"活动中心"];
    if (BPBool(BPKeyMineGame)) [titles addObject:@"游戏中心"];
    if (BPBool(BPKeyMineMall)) [titles addObject:@"会员购"];
    if (BPBool(BPKeyMineLive)) [titles addObject:@"直播"];
    if (BPBool(BPKeyMineClass)) [titles addObject:@"课堂"];
    if (BPBool(BPKeyMineComic)) [titles addObject:@"漫画"];
    if (BPBool(BPKeyMineArticle)) [titles addObject:@"专栏"];
    return titles;
}

%hook BBLiveFullScreenTopBar
- (void)layoutSubviews {
    %orig;
    BPHideMatching((UIView *)self, BPLiveHiddenTitles());
}
%end

%hook BBLiveFullScreenTopBarHD
- (void)layoutSubviews {
    %orig;
    BPHideMatching((UIView *)self, BPLiveHiddenTitles());
}
%end

%hook BBLiveFullScreenCenterBarHD
- (void)layoutSubviews {
    %orig;
    BPHideMatching((UIView *)self, BPLiveHiddenTitles());
}
%end

%hook BBLiveFullScreenBottomBar
- (void)layoutSubviews {
    %orig;
    NSSet *titles = BPLiveHiddenTitles();
    BPHideMatching((UIView *)self, titles);
    if (BPBool(BPKeyLiveShopping)) {
        for (UIView *view in [((UIView *)self).subviews copy]) {
            NSString *name = NSStringFromClass(view.class);
            if ([name containsString:@"Shop"] || [name containsString:@"Shopping"]) {
                view.hidden = YES;
                view.alpha = 0;
            }
        }
    }
}
%end

%hook BBLiveRoomCommonViewController
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    BPHideLiveRepeated((UIViewController *)self);
}
- (void)viewDidLayoutSubviews {
    %orig;
    NSSet *titles = BPLiveHiddenTitles();
    BPHideMatching(((UIViewController *)self).view, titles);
    BPHideLiveClassNames(((UIViewController *)self).view, titles);
}
%end

%hook BBLiveRoomContainerViewControllerHD
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    BPHideLiveRepeated((UIViewController *)self);
}
- (void)viewDidLayoutSubviews {
    %orig;
    if (!BPBool(BPKeyLiveRecommend)) return;
    @try {
        id recommendVC = [(id)self valueForKey:@"recommendVC"];
        if (recommendVC) {
            UIView *view = [recommendVC valueForKey:@"view"];
            view.hidden = YES;
            view.alpha = 0;
        }
    } @catch (NSException *e) {
        (void)e;
    }
}
%end

%hook BBHD2PhoneUserSpaceHomeVC
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    for (NSNumber *delay in @[@0.2, @0.8, @1.8]) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay.doubleValue * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            BPHideMatching(((UIViewController *)self).view, BPMineHiddenTitles());
        });
    }
}
- (void)viewDidLayoutSubviews {
    %orig;
    BPHideMatching(((UIViewController *)self).view, BPMineHiddenTitles());
}
%end
