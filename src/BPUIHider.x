#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import <objc/runtime.h>
#import "BPPreferences.h"
#import "BPCDN.h"

static const void *BPHiddenMarker = &BPHiddenMarker;

static id BPSafeValue(id object, NSString *key) {
    if (!object) return nil;
    @try {
        return [object valueForKey:key];
    } @catch (NSException *e) {
        return nil;
    }
}

static UIView *BPViewFromObject(id object) {
    if (!object) return nil;
    if ([object isKindOfClass:[UIView class]]) return (UIView *)object;
    id view = BPSafeValue(object, @"view");
    return [view isKindOfClass:[UIView class]] ? view : nil;
}

static void BPSetHidden(UIView *view, BOOL hide) {
    if (!view) return;
    if (hide) {
        objc_setAssociatedObject(view, BPHiddenMarker, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        view.hidden = YES;
        view.alpha = 0;
    } else if (objc_getAssociatedObject(view, BPHiddenMarker)) {
        objc_setAssociatedObject(view, BPHiddenMarker, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        view.hidden = NO;
        view.alpha = 1;
    }
}

static void BPHideObject(id object, NSString *key) {
    BPSetHidden(BPViewFromObject(object), BPBool(key));
}

static void BPHideKeyed(id object, NSString *property, NSString *key) {
    BPHideObject(BPSafeValue(object, property), key);
}

static NSSet<NSString *> *BPLiveHiddenTitles(void) {
    NSMutableSet *titles = [NSMutableSet set];
    if (BPBool(BPKeyLiveRecommend)) [titles addObjectsFromArray:@[@"推荐", @"直播推荐"]];
    if (BPBool(BPKeyLiveShopping)) [titles addObjectsFromArray:@[@"购物", @"购物车", @"商品", @"小店", @"带货", @"大家都在买"]];
    if (BPBool(BPKeyLiveGift)) [titles addObjectsFromArray:@[@"礼物", @"送礼", @"礼盒"]];
    if (BPBool(BPKeyLiveActivity)) [titles addObjectsFromArray:@[@"活动", @"活动中心", @"抽奖"]];
    if (BPBool(BPKeyLiveTask)) [titles addObjectsFromArray:@[@"任务", @"背包", @"贵族"]];
    if (BPBool(BPKeyLiveRank)) [titles addObjectsFromArray:@[@"榜单", @"小时榜", @"人气榜", @"排行榜"]];
    if (BPBool(BPKeyLiveReserve)) [titles addObjectsFromArray:@[@"预约"]];
    if (BPBool(BPKeyLiveFans)) [titles addObjectsFromArray:@[@"粉丝团", @"粉丝"]];
    if (BPBool(BPKeyLiveGuard)) [titles addObjectsFromArray:@[@"舰长", @"提督", @"总督", @"大航海"]];
    if (BPBool(BPKeyLivePK)) [titles addObjectsFromArray:@[@"PK", @"连麦", @"连线"]];
    if (BPBool(BPKeyLiveWatchTogether)) [titles addObjectsFromArray:@[@"一起看", @"共同观看"]];
    if (BPBool(BPKeyLiveEmotion)) [titles addObjectsFromArray:@[@"表情"]];
    if (BPBool(BPKeyLiveDanmakuSetting)) [titles addObjectsFromArray:@[@"弹幕设置"]];
    if (BPBool(BPKeyLiveLock)) [titles addObjectsFromArray:@[@"锁屏", @"锁定"]];
    if (BPBool(BPKeyLiveSchedule)) [titles addObjectsFromArray:@[@"赛程", @"互动", @"玩法"]];
    if (BPBool(BPKeyLiveNetworkTip)) [titles addObjectsFromArray:@[@"流量提醒", @"流量"]];
    if (BPBool(BPKeyLiveFollowCard)) [titles addObjectsFromArray:@[@"关注卡", @"关注提示"]];
    if (BPBool(BPKeyLiveRedPacket)) [titles addObjectsFromArray:@[@"红包"]];
    if (BPBool(BPKeyLiveFreeGift)) [titles addObjectsFromArray:@[@"免费礼物", @"礼物气泡"]];
    return titles;
}

static NSSet<NSString *> *BPMineHiddenTitles(void) {
    NSMutableSet *titles = [NSMutableSet set];
    if (BPBool(BPKeyMineCreator)) [titles addObjectsFromArray:@[@"创作中心"]];
    if (BPBool(BPKeyMineUpload)) [titles addObjectsFromArray:@[@"投稿"]];
    if (BPBool(BPKeyMineCreatorHome)) [titles addObjectsFromArray:@[@"创作首页"]];
    if (BPBool(BPKeyMineRecommendService)) [titles addObjectsFromArray:@[@"推荐服务"]];
    if (BPBool(BPKeyMineActivity)) [titles addObjectsFromArray:@[@"活动中心"]];
    if (BPBool(BPKeyMineGame)) [titles addObjectsFromArray:@[@"游戏中心"]];
    if (BPBool(BPKeyMineMall)) [titles addObjectsFromArray:@[@"会员购"]];
    if (BPBool(BPKeyMineLive)) [titles addObjectsFromArray:@[@"直播"]];
    if (BPBool(BPKeyMineClass)) [titles addObjectsFromArray:@[@"课堂"]];
    if (BPBool(BPKeyMineComic)) [titles addObjectsFromArray:@[@"漫画"]];
    if (BPBool(BPKeyMineArticle)) [titles addObjectsFromArray:@[@"专栏"]];
    return titles;
}

static NSArray<NSString *> *BPTokensForLiveKey(NSString *key) {
    if ([key isEqualToString:BPKeyLiveRecommend]) return @[@"Recommend"];
    if ([key isEqualToString:BPKeyLiveShopping]) return @[@"Shop", @"Shopping"];
    if ([key isEqualToString:BPKeyLiveGift]) return @[@"Gift"];
    if ([key isEqualToString:BPKeyLiveActivity]) return @[@"Activity", @"Lottery", @"Pendant", @"OperationNode"];
    if ([key isEqualToString:BPKeyLiveTask]) return @[@"Task", @"Backpack", @"Noble"];
    if ([key isEqualToString:BPKeyLiveRank]) return @[@"Rank"];
    if ([key isEqualToString:BPKeyLiveReserve]) return @[@"Appoint", @"Reserve"];
    if ([key isEqualToString:BPKeyLiveFans]) return @[@"Fans"];
    if ([key isEqualToString:BPKeyLiveGuard]) return @[@"Guard", @"Noble"];
    if ([key isEqualToString:BPKeyLivePK]) return @[@"PK", @"Battle", @"VoiceLink"];
    if ([key isEqualToString:BPKeyLiveWatchTogether]) return @[@"Together", @"MultiView"];
    if ([key isEqualToString:BPKeyLiveEmotion]) return @[@"Emotion"];
    if ([key isEqualToString:BPKeyLiveDanmakuSetting]) return @[@"DanmakuSetting"];
    if ([key isEqualToString:BPKeyLiveLock]) return @[@"Lock"];
    if ([key isEqualToString:BPKeyLiveSchedule]) return @[@"Schedule", @"Topic", @"TabEntrance"];
    if ([key isEqualToString:BPKeyLiveNetworkTip]) return @[@"NetworkTip", @"Network"];
    if ([key isEqualToString:BPKeyLiveFollowCard]) return @[@"FollowCard", @"AttentionTip"];
    if ([key isEqualToString:BPKeyLiveRedPacket]) return @[@"RedPacket"];
    if ([key isEqualToString:BPKeyLiveFreeGift]) return @[@"Bubble", @"QuickGift"];
    return @[];
}

static NSArray<NSString *> *BPTokensForMineKey(NSString *key) {
    if ([key isEqualToString:BPKeyMineCreator]) return @[@"Creator"];
    if ([key isEqualToString:BPKeyMineUpload]) return @[@"Upload"];
    if ([key isEqualToString:BPKeyMineCreatorHome]) return @[@"CreatorHome"];
    if ([key isEqualToString:BPKeyMineRecommendService]) return @[@"RecommendService", @"Recommend"];
    if ([key isEqualToString:BPKeyMineActivity]) return @[@"Activity"];
    if ([key isEqualToString:BPKeyMineGame]) return @[@"Game"];
    if ([key isEqualToString:BPKeyMineMall]) return @[@"Mall"];
    if ([key isEqualToString:BPKeyMineLive]) return @[@"Live"];
    if ([key isEqualToString:BPKeyMineClass]) return @[@"Cheese"];
    if ([key isEqualToString:BPKeyMineComic]) return @[@"Comic", @"Manga"];
    if ([key isEqualToString:BPKeyMineArticle]) return @[@"Article"];
    return @[];
}

static NSString *BPTextOfView(UIView *view) {
    if ([view isKindOfClass:[UILabel class]]) {
        UILabel *label = (UILabel *)view;
        if (label.text.length) return label.text;
        if (label.attributedText.string.length) return label.attributedText.string;
    }
    if ([view isKindOfClass:[UIButton class]]) {
        UIButton *button = (UIButton *)view;
        NSString *title = [button titleForState:UIControlStateNormal];
        if (title.length) return title;
        if (button.titleLabel.text.length) return button.titleLabel.text;
        if (button.titleLabel.attributedText.string.length) return button.titleLabel.attributedText.string;
        NSString *current = [button titleForState:button.state];
        if (current.length) return current;
    }
    if ([view isKindOfClass:[UITextView class]]) {
        UITextView *textView = (UITextView *)view;
        if (textView.text.length) return textView.text;
        if (textView.attributedText.string.length) return textView.attributedText.string;
    }
    if (view.accessibilityLabel.length) return view.accessibilityLabel;
    if (view.accessibilityValue.length) return view.accessibilityValue;
    return nil;
}

static BOOL BPTextMatches(NSString *text, NSSet<NSString *> *titles) {
    if (!text.length) return NO;
    for (NSString *title in titles) {
        if ([text isEqualToString:title] || [text containsString:title]) return YES;
    }
    return NO;
}

static NSArray *BPFilterMineItemArray(NSArray *items) {
    NSSet *titles = BPMineHiddenTitles();
    if (!titles.count || ![items isKindOfClass:[NSArray class]] || !items.count) return items;
    NSMutableArray *filtered = [NSMutableArray array];
    for (id item in items) {
        NSString *title = nil;
        if ([item isKindOfClass:[NSDictionary class]]) {
            title = ((NSDictionary *)item)[@"title"];
        } else {
            @try {
                title = [item valueForKey:@"title"];
            } @catch (NSException *e) {
                (void)e;
            }
        }
        if ([title isKindOfClass:[NSString class]] && BPTextMatches(title, titles)) continue;
        [filtered addObject:item];
    }
    return filtered.count == items.count ? items : filtered;
}

static UIView *BPContainerToHideForMatch(UIView *view) {
    UIView *target = view;
    UIView *ancestor = view.superview;
    for (int i = 0; i < 6 && ancestor; i++) {
        NSString *name = NSStringFromClass(ancestor.class);
        if ([ancestor isKindOfClass:[UICollectionViewCell class]] ||
            [ancestor isKindOfClass:[UITableViewCell class]] ||
            [ancestor isKindOfClass:[UICollectionReusableView class]] ||
            [ancestor isKindOfClass:[UIControl class]] ||
            [name containsString:@"Entrance"] ||
            [name containsString:@"ItemView"] ||
            [name containsString:@"Cell"]) {
            target = ancestor;
        }
        if ([ancestor isKindOfClass:[UICollectionView class]] ||
            [ancestor isKindOfClass:[UITableView class]]) break;
        ancestor = ancestor.superview;
    }
    return target;
}

static void BPUnhideMarked(UIView *root) {
    if (!root) return;
    for (UIView *subview in [root.subviews copy]) {
        if (objc_getAssociatedObject(subview, BPHiddenMarker)) {
            objc_setAssociatedObject(subview, BPHiddenMarker, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            subview.hidden = NO;
            subview.alpha = 1;
        }
        BPUnhideMarked(subview);
    }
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
        if (BPTextMatches(text, titles)) {
            BPSetHidden(BPContainerToHideForMatch(subview), YES);
            continue;
        }
        BPHideMatching(subview, titles);
    }
}

static BOOL BPClassLooksLikeComponent(NSString *name) {
    static NSArray<NSString *> *suffixes;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        suffixes = @[@"View", @"Button", @"Btn", @"Bar", @"Entrance", @"Module",
                     @"Item", @"Tag", @"Pendant", @"Widget", @"Label", @"Icon",
                     @"Container", @"Cell", @"Control"];
    });
    for (NSString *suffix in suffixes) {
        if ([name containsString:suffix]) return YES;
    }
    return NO;
}

static void BPHideByTokens(UIView *root, NSArray<NSString *> *tokens) {
    if (!root || tokens.count == 0) return;
    for (UIView *subview in [root.subviews copy]) {
        NSString *name = NSStringFromClass(subview.class);
        if ([name containsString:@"Danmaku"] ||
            [name containsString:@"Message"] ||
            [name containsString:@"Comment"] ||
            [name containsString:@"Chat"]) {
            continue;
        }
        BOOL matched = NO;
        for (NSString *token in tokens) {
            if ([name containsString:token] && BPClassLooksLikeComponent(name)) {
                matched = YES;
                break;
            }
        }
        if (matched) {
            BPSetHidden(subview, YES);
            continue;
        }
        BPHideByTokens(subview, tokens);
    }
}

static void BPApplyLiveBar(id bar) {
    BPHideKeyed(bar, @"recommendBtn", BPKeyLiveRecommend);
    BPHideKeyed(bar, @"fansEntryBtn", BPKeyLiveFans);
    BPHideKeyed(bar, @"followBtn", BPKeyLiveFollowCard);
    BPHideKeyed(bar, @"tipView", BPKeyLiveFollowCard);
    BPHideKeyed(bar, @"onlineGoldRankView", BPKeyLiveRank);
    BPHideKeyed(bar, @"contributionRankView", BPKeyLiveRank);
    BPHideKeyed(bar, @"popularRankEntryView", BPKeyLiveRank);
    BPHideKeyed(bar, @"areaRankEntryView", BPKeyLiveRank);
    BPHideKeyed(bar, @"mixedRankEntryView", BPKeyLiveRank);
    BPHideKeyed(bar, @"appointmentEntryView", BPKeyLiveReserve);
    BPHideKeyed(bar, @"officialProgrammeView", BPKeyLiveSchedule);
    BPHideKeyed(bar, @"playPendantView", BPKeyLiveActivity);
    BPHideKeyed(bar, @"topicEntranceView", BPKeyLiveSchedule);
    BPHideKeyed(bar, @"tabEntranceView", BPKeyLiveSchedule);
    BPHideKeyed(bar, @"multiViewEntryView", BPKeyLiveWatchTogether);
    BPHideKeyed(bar, @"superChatPanelView", BPKeyLiveRedPacket);

    BPHideKeyed(bar, @"giftButton", BPKeyLiveGift);
    BPHideKeyed(bar, @"quickGiftButton", BPKeyLiveGift);
    BPHideKeyed(bar, @"giftButtonRedNoticeView", BPKeyLiveGift);
    BPHideKeyed(bar, @"emotionButton", BPKeyLiveEmotion);
    BPHideKeyed(bar, @"danmakuSettingButton", BPKeyLiveDanmakuSetting);
    BPHideKeyed(bar, @"bubbleModule", BPKeyLiveFreeGift);

    id shopModule = BPSafeValue(bar, @"shopModule");
    BPHideObject(shopModule, BPKeyLiveShopping);
    BPHideObject(BPSafeValue(shopModule, @"shoppingEntranceController"), BPKeyLiveShopping);
    BPHideObject(BPSafeValue(bar, @"emotionModule"), BPKeyLiveEmotion);

    id entranceArray = BPSafeValue(bar, @"entranceArray");
    if ([entranceArray isKindOfClass:[NSArray class]]) {
        NSMutableArray<NSString *> *tokens = [NSMutableArray array];
        for (NSString *key in @[BPKeyLiveGift, BPKeyLiveShopping, BPKeyLiveActivity,
                                BPKeyLiveTask, BPKeyLiveRank, BPKeyLiveReserve,
                                BPKeyLiveFans, BPKeyLiveGuard, BPKeyLivePK,
                                BPKeyLiveWatchTogether, BPKeyLiveEmotion,
                                BPKeyLiveSchedule, BPKeyLiveRedPacket]) {
            if (BPBool(key)) [tokens addObjectsFromArray:BPTokensForLiveKey(key)];
        }
        BPHideByTokens((UIView *)bar, tokens);
    }

    NSMutableArray<NSString *> *allTokens = [NSMutableArray array];
    for (NSString *key in @[BPKeyLiveRecommend, BPKeyLiveShopping, BPKeyLiveGift,
                            BPKeyLiveActivity, BPKeyLiveTask, BPKeyLiveRank,
                            BPKeyLiveReserve, BPKeyLiveFans, BPKeyLiveGuard,
                            BPKeyLivePK, BPKeyLiveWatchTogether, BPKeyLiveEmotion,
                            BPKeyLiveDanmakuSetting, BPKeyLiveLock, BPKeyLiveSchedule,
                            BPKeyLiveNetworkTip, BPKeyLiveFollowCard, BPKeyLiveRedPacket,
                            BPKeyLiveFreeGift]) {
        if (BPBool(key)) [allTokens addObjectsFromArray:BPTokensForLiveKey(key)];
    }
    BPHideByTokens((UIView *)bar, allTokens);
}

static void BPApplyLiveCenterBar(id bar) {
    BPHideKeyed(bar, @"activityOperationView", BPKeyLiveActivity);
    BPHideKeyed(bar, @"lotteryNodeContainerView", BPKeyLiveActivity);
    BPHideKeyed(bar, @"topOperationNodeView", BPKeyLiveActivity);
    BPHideKeyed(bar, @"bottomOperationNodeView", BPKeyLiveActivity);
    BPHideKeyed(bar, @"rightBarView", BPKeyLiveRank);
}

static NSArray<UIWindow *> *BPAllWindows(void) {
    NSMutableArray *windows = [NSMutableArray array];
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            [windows addObject:window];
        }
    }
    return windows;
}

static void BPCollectControllerViews(UIViewController *controller, NSString *token, NSMutableArray<UIView *> *views) {
    if (!controller) return;
    if ([NSStringFromClass(controller.class) containsString:token] && controller.isViewLoaded && controller.view) {
        [views addObject:controller.view];
    }
    if (controller.presentedViewController) {
        BPCollectControllerViews(controller.presentedViewController, token, views);
    }
    if ([controller isKindOfClass:[UINavigationController class]]) {
        BPCollectControllerViews(((UINavigationController *)controller).topViewController, token, views);
    }
    if ([controller isKindOfClass:[UITabBarController class]]) {
        BPCollectControllerViews(((UITabBarController *)controller).selectedViewController, token, views);
    }
    for (UIViewController *child in controller.childViewControllers) {
        BPCollectControllerViews(child, token, views);
    }
}

static NSArray<UIView *> *BPViewsForControllerToken(NSString *token) {
    NSMutableArray<UIView *> *views = [NSMutableArray array];
    for (UIWindow *window in BPAllWindows()) {
        BPCollectControllerViews(window.rootViewController, token, views);
    }
    return views;
}

static BOOL BPAnyVisibleControllerView(NSString *token) {
    for (UIView *view in BPViewsForControllerToken(token)) {
        if (view.window) return YES;
    }
    return NO;
}

static void BPApplyBarsInTree(UIView *root) {
    if (!root) return;
    for (UIView *subview in [root.subviews copy]) {
        NSString *name = NSStringFromClass(subview.class);
        if ([name containsString:@"CenterBar"]) {
            BPApplyLiveCenterBar(subview);
        } else if ([name containsString:@"TopBar"] || [name containsString:@"BottomBar"]) {
            BPApplyLiveBar(subview);
        }
        BPApplyBarsInTree(subview);
    }
}

static BOOL BPAdaptLiveLayoutEnabled(void);
static void BPCenterLivePlayerViewsEverywhere(void);

static void BPHideLiveEverywhere(void) {
    NSMutableArray<NSString *> *tokens = [NSMutableArray array];
    for (NSString *key in @[BPKeyLiveRecommend, BPKeyLiveShopping, BPKeyLiveGift,
                            BPKeyLiveActivity, BPKeyLiveTask, BPKeyLiveRank,
                            BPKeyLiveReserve, BPKeyLiveFans, BPKeyLiveGuard,
                            BPKeyLivePK, BPKeyLiveWatchTogether, BPKeyLiveEmotion,
                            BPKeyLiveDanmakuSetting, BPKeyLiveLock, BPKeyLiveSchedule,
                            BPKeyLiveNetworkTip, BPKeyLiveFollowCard, BPKeyLiveRedPacket,
                            BPKeyLiveFreeGift]) {
        if (BPBool(key)) [tokens addObjectsFromArray:BPTokensForLiveKey(key)];
    }
    NSSet *titles = BPLiveHiddenTitles();
    for (UIView *view in BPViewsForControllerToken(@"LiveRoom")) {
        BPUnhideMarked(view);
        BPApplyBarsInTree(view);
        BPHideMatching(view, titles);
        BPHideByTokens(view, tokens);
    }
    if (BPBool(BPKeyLiveRecommend)) {
        for (UIView *view in BPViewsForControllerToken(@"LiveRoomRecommend")) {
            BPSetHidden(view, YES);
        }
    }
    BPCenterLivePlayerViewsEverywhere();
 }

static void BPApplyMineTokens(UIView *root) {
    NSMutableArray<NSString *> *tokens = [NSMutableArray array];
    for (NSString *key in @[BPKeyMineCreator, BPKeyMineUpload, BPKeyMineCreatorHome,
                            BPKeyMineRecommendService, BPKeyMineActivity, BPKeyMineGame,
                            BPKeyMineMall, BPKeyMineLive, BPKeyMineClass,
                            BPKeyMineComic, BPKeyMineArticle]) {
        if (BPBool(key)) [tokens addObjectsFromArray:BPTokensForMineKey(key)];
    }
    BPHideByTokens(root, tokens);
}

static void BPMineHideEverywhere(void) {
    NSSet *titles = BPMineHiddenTitles();
    NSMutableArray<UIView *> *views = [NSMutableArray array];
    [views addObjectsFromArray:BPViewsForControllerToken(@"UserCenter")];
    [views addObjectsFromArray:BPViewsForControllerToken(@"UserSpaceHome")];
    for (UIView *view in views) {
        BPUnhideMarked(view);
        BPHideMatching(view, titles);
        BPApplyMineTokens(view);
    }
}

static BOOL BPAdaptLiveLayoutEnabled(void) {
    return BPBool(BPKeyLiveAdapt);
}

static BOOL BPLiveLayoutActive(void) {
    static BOOL cached = NO;
    static CFAbsoluteTime cachedAt = 0;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    if (now - cachedAt < 0.5) return cached;
    cachedAt = now;
    cached = BPAnyVisibleControllerView(@"LiveRoom");
    return cached;
}

static CGSize BPCurrentWindowSize(void) {
    UIWindow *window = BPTopViewController().view.window;
    if (window) return window.bounds.size;
    for (UIWindow *candidate in BPAllWindows()) {
        if (candidate.bounds.size.width > 0 && candidate.bounds.size.height > 0) {
            return candidate.bounds.size;
        }
    }
    return UIScreen.mainScreen.bounds.size;
}

static CGRect BPAspectFitCenteredFrame(CGRect frame, CGSize size) {
    if (frame.size.width <= 0 || frame.size.height <= 0 || size.width <= 0 || size.height <= 0) return frame;
    frame.origin = CGPointMake((size.width - frame.size.width) / 2.0,
                               (size.height - frame.size.height) / 2.0);
    return frame;
}

static void BPCenterViewAspectInSuperview(UIView *view) {
    if (!view.superview) return;
    CGRect frame = view.frame;
    CGRect centered = BPAspectFitCenteredFrame(frame, view.superview.bounds.size);
    if (fabs(centered.origin.x - frame.origin.x) > 0.5 || fabs(centered.origin.y - frame.origin.y) > 0.5) {
        view.frame = centered;
    }
}

static BOOL BPLivePlayerRenderClass(NSString *name) {
    return [name containsString:@"IJKSDLGLView"] ||
           [name containsString:@"IJKAVPlayerLayerView"] ||
           [name containsString:@"BBLiveAVPlayerView"];
}

static void BPFixPlayerLayerGravity(UIView *view) {
    if (![view respondsToSelector:@selector(playerLayer)]) return;
    AVPlayerLayer *layer = nil;
    @try {
        layer = [view valueForKey:@"playerLayer"];
    } @catch (NSException *e) {
        return;
    }
    if ([layer isKindOfClass:[AVPlayerLayer class]]) {
        layer.videoGravity = AVLayerVideoGravityResizeAspect;
    }
}

static void BPCenterLivePlayerViewsIn(UIView *root) {
    if (!root) return;
    for (UIView *subview in [root.subviews copy]) {
        if (BPLivePlayerRenderClass(NSStringFromClass(subview.class))) {
            BPFixPlayerLayerGravity(subview);
            BPCenterViewAspectInSuperview(subview);
        }
        BPCenterLivePlayerViewsIn(subview);
    }
}

static void BPCenterLivePlayerViewsEverywhere(void) {
    if (!BPAdaptLiveLayoutEnabled()) return;
    for (UIView *view in BPViewsForControllerToken(@"LiveRoom")) {
        if (view.window) BPCenterLivePlayerViewsIn(view);
    }
}

// MARK: - Live bars (real classes used by the app)

%hook BBLivePoliticalFullScreenTopBar
- (void)layoutSubviews {
    %orig;
    BPApplyLiveBar(self);
}
%end

%hook BBLiveFullScreenTopBar
- (void)layoutSubviews {
    %orig;
    BPApplyLiveBar(self);
}
- (void)setRecommendBtnHidden:(BOOL)hidden {
    if (BPBool(BPKeyLiveRecommend)) hidden = YES;
    %orig;
}
%end

%hook BBLiveFullScreenTopBarHD
- (void)layoutSubviews {
    %orig;
    BPApplyLiveBar(self);
}
%end

%hook BBLiveBaseFullScreenBottomBar
- (void)layoutSubviews {
    %orig;
    BPApplyLiveBar(self);
}
%end

%hook BBLiveBaseFullScreenTopBar
- (void)layoutSubviews {
    %orig;
    BPApplyLiveBar(self);
}
%end

%hook BBLiveVerticalTopBar
- (void)layoutSubviews {
    %orig;
    BPApplyLiveBar(self);
}
%end

%hook BBLiveVerticalTopBarHD
- (void)layoutSubviews {
    %orig;
    BPApplyLiveBar(self);
}
%end

%hook BBLivePoliticalFullScreenBottomBar
- (void)layoutSubviews {
    %orig;
    BPApplyLiveBar(self);
}
- (void)layout {
    %orig;
    BPApplyLiveBar(self);
}
- (void)setGiftButtonHidden:(BOOL)hidden {
    if (BPBool(BPKeyLiveGift)) hidden = YES;
    %orig;
}
- (void)setGiftRedNoticeViewHidden:(BOOL)hidden {
    if (BPBool(BPKeyLiveGift)) hidden = YES;
    %orig;
}
- (void)setDanmakuSettingHidden:(BOOL)hidden {
    if (BPBool(BPKeyLiveDanmakuSetting)) hidden = YES;
    %orig;
}
%end

%hook BBLiveFullScreenBottomBar
- (void)layoutSubviews {
    %orig;
    BPApplyLiveBar(self);
}
- (void)layout {
    %orig;
    BPApplyLiveBar(self);
}
- (void)setGiftButtonHidden:(BOOL)hidden {
    if (BPBool(BPKeyLiveGift)) hidden = YES;
    %orig;
}
- (void)setGiftRedNoticeViewHidden:(BOOL)hidden {
    if (BPBool(BPKeyLiveGift)) hidden = YES;
    %orig;
}
- (void)setDanmakuSettingHidden:(BOOL)hidden {
    if (BPBool(BPKeyLiveDanmakuSetting)) hidden = YES;
    %orig;
}
%end

%hook BBLiveVerticalBottomBar
- (void)layoutSubviews {
    %orig;
    BPApplyLiveBar(self);
}
- (void)layout {
    %orig;
    BPApplyLiveBar(self);
}
- (void)setGiftButtonHidden:(BOOL)hidden {
    if (BPBool(BPKeyLiveGift)) hidden = YES;
    %orig;
}
- (void)setGiftRedNoticeViewHidden:(BOOL)hidden {
    if (BPBool(BPKeyLiveGift)) hidden = YES;
    %orig;
}
%end

%hook BBLiveBottomBarEmotionModule
- (void)setEmotionHidden:(BOOL)hidden {
    if (BPBool(BPKeyLiveEmotion)) hidden = YES;
    %orig;
}
%end

%hook BBLivePoliticalFullScreenCenterBar
- (void)layoutSubviews {
    %orig;
    BPApplyLiveCenterBar(self);
}
%end

%hook BBLiveFullScreenCenterBar
- (void)layoutSubviews {
    %orig;
    BPApplyLiveCenterBar(self);
}
%end

%hook BBLiveFullScreenCenterBarHD
- (void)layoutSubviews {
    %orig;
    BPApplyLiveCenterBar(self);
}
%end

%hook BBLiveVerticalCenterBar
- (void)layoutSubviews {
    %orig;
    BPApplyLiveCenterBar(self);
}
%end

%hook BBLiveVerticalCenterBarHD
- (void)layoutSubviews {
    %orig;
    BPApplyLiveCenterBar(self);
}
%end

%hook BBLivePlayerViewLifeCycle
- (void)_playerLayoutDidChangedForFrame:(CGRect)frame {
    if (!BPAdaptLiveLayoutEnabled()) {
        %orig;
        return;
    }
    %orig(BPAspectFitCenteredFrame(frame, BPCurrentWindowSize()));
}
- (void)relayoutPlayerFrameIsHorizontalScreen:(BOOL)horizontal {
    %orig;
    if (BPAdaptLiveLayoutEnabled()) {
        dispatch_async(dispatch_get_main_queue(), ^{ BPCenterLivePlayerViewsEverywhere(); });
    }
}
- (void)relayoutPlayerPositionWithRatio:(double)ratio isHorizontalScreen:(BOOL)horizontal {
    %orig;
    if (BPAdaptLiveLayoutEnabled()) {
        dispatch_async(dispatch_get_main_queue(), ^{ BPCenterLivePlayerViewsEverywhere(); });
    }
}
%end

%hook BBLivePlayerViewLifeCycleHD
- (void)relayoutPlayerFrameIsHorizontalScreen:(BOOL)horizontal {
    %orig;
    if (BPAdaptLiveLayoutEnabled()) {
        dispatch_async(dispatch_get_main_queue(), ^{ BPCenterLivePlayerViewsEverywhere(); });
    }
}
- (void)relayoutPlayerPositionWithRatio:(double)ratio isHorizontalScreen:(BOOL)horizontal {
    %orig;
    if (BPAdaptLiveLayoutEnabled()) {
        dispatch_async(dispatch_get_main_queue(), ^{ BPCenterLivePlayerViewsEverywhere(); });
    }
}
%end

%hook BBLiveHierarchyViewManager
- (void)playerViewWrapper:(UIView *)wrapper layoutDidChanged:(CGRect)frame {
    if (!BPAdaptLiveLayoutEnabled()) {
        %orig;
        return;
    }
    CGSize size = wrapper.superview ? wrapper.superview.bounds.size : BPCurrentWindowSize();
    %orig(wrapper, BPAspectFitCenteredFrame(frame, size));
}
%end

%hook IJKSDLGLView
- (void)layoutSubviews {
    %orig;
    if (BPAdaptLiveLayoutEnabled() && BPLiveLayoutActive()) {
        BPCenterViewAspectInSuperview((UIView *)self);
    }
}
%end

%hook BBLiveAVPlayerView
- (void)layoutSubviews {
    %orig;
    if (BPAdaptLiveLayoutEnabled() && BPLiveLayoutActive()) {
        BPFixPlayerLayerGravity((UIView *)self);
        BPCenterViewAspectInSuperview((UIView *)self);
    }
}
%end

// MARK: - Live room / mine page

%hook BBLiveRoomContainerViewControllerHD
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    if (BPBool(BPKeyLiveRecommend)) {
        @try {
            id recommendVC = [(id)self valueForKey:@"recommendVC"];
            if (recommendVC) BPSetHidden([(id)recommendVC valueForKey:@"view"], YES);
        } @catch (NSException *e) {
            (void)e;
        }
    }
    BPHideLiveEverywhere();
}
- (void)viewDidLayoutSubviews {
    %orig;
    BPHideLiveEverywhere();
}
%end

%hook BBLiveRoomCommonViewController
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    BPHideLiveEverywhere();
}
- (void)viewDidLayoutSubviews {
    %orig;
    BPHideLiveEverywhere();
}
%end

%hook BBLiveRoomRecommendViewControllerHD
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    if (BPBool(BPKeyLiveRecommend)) BPSetHidden(((UIViewController *)self).view, YES);
}
%end

%hook BBHD2PhoneUserSpaceHomeVC
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    BPMineHideEverywhere();
}
- (void)viewDidLayoutSubviews {
    %orig;
    BPMineHideEverywhere();
}
%end

%hook _TtC56srcs_app_mtc_hd_biz_BBHD2_UserCenter2_usercenter_library24FeatureSectionController
- (NSArray *)sectionController:(id)sectionController viewModelsForObject:(id)object {
    NSArray *models = %orig;
    return BPFilterMineItemArray(models);
}
%end

%hook _TtC56srcs_app_mtc_hd_biz_BBHD2_UserCenter2_usercenter_library15UserCenterModel
- (void)setFeatures:(NSArray *)features {
    %orig(BPFilterMineItemArray(features));
}
- (void)setRecommendItems:(NSArray *)items {
    %orig(BPFilterMineItemArray(items));
}
- (void)setMoreItems:(NSArray *)items {
    %orig(BPFilterMineItemArray(items));
}
- (void)setIsNeedShowUploadBtn:(BOOL)value {
    if (BPBool(BPKeyMineUpload)) value = NO;
    %orig(value);
}
- (void)setIsNeedShowCreative:(BOOL)value {
    if (BPBool(BPKeyMineCreator) || BPBool(BPKeyMineCreatorHome)) value = NO;
    %orig(value);
}
%end

%hook _TtC56srcs_app_mtc_hd_biz_BBHD2_UserCenter2_usercenter_library24UserCenterViewController
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    BPMineHideEverywhere();
}
- (void)viewDidLayoutSubviews {
    %orig;
    BPMineHideEverywhere();
}
%end

%ctor {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:YES block:^(NSTimer *timer) {
            if (BPAnyVisibleControllerView(@"LiveRoom")) {
                BPHideLiveEverywhere();
            }
            if (BPAnyVisibleControllerView(@"UserCenter") || BPAnyVisibleControllerView(@"UserSpaceHome")) {
                BPMineHideEverywhere();
            }
        }];
    });
}
