#import "BPSettings.h"
#import "BPCDN.h"
#import "BPSponsorBlock.h"

@implementation BPSettingItem
+ (instancetype)switchItem:(NSString *)title key:(NSString *)key defaultValue:(BOOL)value {
    BPSettingItem *item = [BPSettingItem new];
    item.title = title;
    item.key = key;
    item.type = BPSettingItemTypeSwitch;
    item.defaultValue = value;
    return item;
}
+ (instancetype)submenu:(NSString *)title children:(NSArray<BPSettingItem *> *)children {
    BPSettingItem *item = [BPSettingItem new];
    item.title = title;
    item.type = BPSettingItemTypeSubmenu;
    item.children = children;
    return item;
}
+ (instancetype)action:(NSString *)title action:(void (^)(void))action {
    BPSettingItem *item = [BPSettingItem new];
    item.title = title;
    item.type = BPSettingItemTypeAction;
    item.action = action;
    return item;
}
@end

@implementation BPSection
+ (instancetype)title:(NSString *)title items:(NSArray<BPSettingItem *> *)items {
    BPSection *section = [BPSection new];
    section.title = title;
    section.items = items;
    return section;
}
@end

@interface BPBiliPlusVC ()
@property(nonatomic, copy) NSArray<BPSection *> *sections;
@end

NSArray<BPSection *> *BPRootSections(void);

@implementation BPBiliPlusVC

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    if ([self.title isEqualToString:@"BiliPlus"]) {
        self.sections = BPRootSections();
        [self.tableView reloadData];
    }
}

- (instancetype)initWithSections:(NSArray<BPSection *> *)sections title:(NSString *)title {
    self = [super initWithStyle:UITableViewStyleInsetGrouped];
    if (self) {
        _sections = sections;
        self.title = title;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = 52;
    self.tableView.backgroundColor = UIColor.systemGroupedBackgroundColor;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return self.sections.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.sections[section].items.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return self.sections[section].title;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    return self.sections[section].footer;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    BPSettingItem *item = self.sections[indexPath.section].items[indexPath.row];
    if (item.type == BPSettingItemTypeSwitch) {
        static NSString *cellID = @"BPSwitchCell";
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellID];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cellID];
            UISwitch *sw = [UISwitch new];
            sw.tag = 0x42;
            [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = sw;
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
        }
        cell.textLabel.text = item.title;
        cell.detailTextLabel.text = item.subtitle;
        UISwitch *sw = (UISwitch *)cell.accessoryView;
        sw.on = item.key ? BPBool(item.key) : item.defaultValue;
        return cell;
    }

    static NSString *cellID = @"BPArrowCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellID];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cellID];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    cell.textLabel.text = item.title;
    cell.detailTextLabel.text = item.subtitle;
    return cell;
}

- (void)switchChanged:(UISwitch *)sender {
    UIView *view = sender;
    while (view && ![view isKindOfClass:[UITableViewCell class]]) view = view.superview;
    UITableViewCell *cell = (UITableViewCell *)view;
    NSIndexPath *indexPath = [self.tableView indexPathForCell:cell];
    if (!indexPath) return;
    BPSettingItem *item = self.sections[indexPath.section].items[indexPath.row];
    if (item.key) BPSetBool(item.key, sender.isOn);
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    BPSettingItem *item = self.sections[indexPath.section].items[indexPath.row];
    if (item.type == BPSettingItemTypeSubmenu) {
        BPBiliPlusVC *vc = [[BPBiliPlusVC alloc] initWithSections:@[[BPSection title:@"" items:item.children ?: @[]]]
                                                             title:item.title];
        [self.navigationController pushViewController:vc animated:YES];
    } else if (item.type == BPSettingItemTypeAction) {
        if (item.action) item.action();
    }
}

@end

static BPSettingItem *BPSwitch(NSString *title, NSString *key, BOOL value) {
    return [BPSettingItem switchItem:title key:key defaultValue:value];
}

static void BPEditString(NSString *title, NSString *key) {
    UIViewController *top = BPTopViewController();
    if (!top) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                   message:nil
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.text = BPString(key);
        textField.placeholder = title;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        BPSetString(key, alert.textFields.firstObject.text);
    }]];
    [top presentViewController:alert animated:YES completion:nil];
}

NSArray<BPSection *> *BPRootSections(void) {
    BPSection *ads = [BPSection title:@"广告拦截" items:@[
        BPSwitch(@"广告拦截总开关", BPKeyAdMaster, YES),
        BPSwitch(@"冷启动开屏广告", BPKeyAdSplashCold, YES),
        BPSwitch(@"热启动/解锁开屏广告", BPKeyAdSplashHot, YES),
        BPSwitch(@"首页推荐流广告", BPKeyAdFeed, YES),
        BPSwitch(@"详情页相关推荐广告", BPKeyAdDetailRelated, YES),
        BPSwitch(@"播放器内嵌广告", BPKeyAdInlinePlayer, YES),
        BPSwitch(@"暂停广告", BPKeyAdPause, YES),
        BPSwitch(@"搜索广告", BPKeyAdSearch, YES),
        BPSwitch(@"番剧/影视广告", BPKeyAdPgc, YES),
        BPSwitch(@"直播广告", BPKeyAdLive, YES),
        BPSwitch(@"直播购物推荐", BPKeyAdLiveShopping, YES),
        BPSwitch(@"我的页面商城广告", BPKeyAdMine, YES),
        BPSwitch(@"Story 广告", BPKeyAdStory, YES),
        BPSwitch(@"广告深度清理", BPKeyAdDeepClean, YES),
        BPSwitch(@"隐私追踪参数清理", BPKeyAdPrivacyClean, YES),
    ]];

    BPSection *live = [BPSection title:@"直播界面" items:@[
        BPSwitch(@"直播推荐", BPKeyLiveRecommend, NO),
        BPSwitch(@"购物/大家都在买", BPKeyLiveShopping, NO),
        BPSwitch(@"礼物", BPKeyLiveGift, NO),
        BPSwitch(@"活动挂件", BPKeyLiveActivity, NO),
        BPSwitch(@"任务/背包/贵族", BPKeyLiveTask, NO),
        BPSwitch(@"榜单入口", BPKeyLiveRank, NO),
        BPSwitch(@"预约", BPKeyLiveReserve, NO),
        BPSwitch(@"粉丝团", BPKeyLiveFans, NO),
        BPSwitch(@"舰长/贵族", BPKeyLiveGuard, NO),
        BPSwitch(@"PK/连麦", BPKeyLivePK, NO),
        BPSwitch(@"一起看", BPKeyLiveWatchTogether, NO),
        BPSwitch(@"表情", BPKeyLiveEmotion, NO),
        BPSwitch(@"弹幕设置", BPKeyLiveDanmakuSetting, NO),
        BPSwitch(@"锁屏", BPKeyLiveLock, NO),
        BPSwitch(@"赛程/互动入口", BPKeyLiveSchedule, NO),
        BPSwitch(@"流量提醒", BPKeyLiveNetworkTip, NO),
        BPSwitch(@"关注卡/关注提示", BPKeyLiveFollowCard, NO),
        BPSwitch(@"红包", BPKeyLiveRedPacket, NO),
        BPSwitch(@"免费礼物气泡", BPKeyLiveFreeGift, NO),
    ]];

    BPSection *mine = [BPSection title:@"我的页面" items:@[
        BPSwitch(@"创作中心", BPKeyMineCreator, NO),
        BPSwitch(@"投稿", BPKeyMineUpload, NO),
        BPSwitch(@"创作首页", BPKeyMineCreatorHome, NO),
        BPSwitch(@"推荐服务", BPKeyMineRecommendService, NO),
        BPSwitch(@"活动中心", BPKeyMineActivity, NO),
        BPSwitch(@"游戏中心", BPKeyMineGame, NO),
        BPSwitch(@"会员购", BPKeyMineMall, NO),
        BPSwitch(@"直播", BPKeyMineLive, NO),
        BPSwitch(@"课堂", BPKeyMineClass, NO),
        BPSwitch(@"漫画", BPKeyMineComic, NO),
        BPSwitch(@"专栏", BPKeyMineArticle, NO),
    ]];

    NSString *preferred = BPString(BPKeyCDNPreferred) ?: @"auto";
    NSArray *preferredNames = @[@[@"自动选择", @"auto"], @[@"阿里云 CDN", @"ali"],
                                @[@"腾讯云 CDN", @"tencent"], @[@"华为云 CDN", @"huawei"],
                                @[@"B站自建 CDN", @"self"]];
    NSMutableArray *preferredItems = [NSMutableArray array];
    for (NSArray *pair in preferredNames) {
        NSString *name = pair[0];
        NSString *code = pair[1];
        BPSettingItem *choice = [BPSettingItem action:[NSString stringWithFormat:@"%@%@", [preferred isEqualToString:code] ? @"✓ " : @"", name]
                                                    action:^{
            BPSetString(BPKeyCDNPreferred, code);
            UIViewController *top = BPTopViewController();
            [top.navigationController popViewControllerAnimated:YES];
        }];
        [preferredItems addObject:choice];
    }
    BPSettingItem *preferredItem = [BPSettingItem submenu:@"优先 CDN" children:preferredItems];
    NSString *preferredName = @"自动选择";
    for (NSArray *pair in preferredNames) {
        if ([preferred isEqualToString:pair[1]]) preferredName = pair[0];
    }
    preferredItem.subtitle = [NSString stringWithFormat:@"当前：%@", preferredName];

    BPSection *cdn = [BPSection title:@"CDN" items:@[
        BPSwitch(@"CDN 优选", BPKeyCDNEnabled, YES),
        BPSwitch(@"自动优选", BPKeyCDNAuto, YES),
        BPSwitch(@"显示当前 CDN", BPKeyCDNShowCurrent, YES),
        preferredItem,
        [BPSettingItem action:@"CDN 节点测速" action:^{ BPRunCDNSpeedTest(); }],
        [BPSettingItem action:@"显示当前播放信息" action:^{ BPShowPlaybackInfo(); }],
    ]];

    BPSection *sb = [BPSection title:@"空降助手" items:@[
        BPSwitch(@"启用空降助手", BPKeySBEnabled, YES),
        BPSwitch(@"自动跳过", BPKeySBAutoSkip, YES),
        BPSwitch(@"显示跳过按钮", BPKeySBShowButton, YES),
        BPSwitch(@"跳过之后自动隐藏", BPKeySBHideAfterSkip, YES),
        BPSwitch(@"赞助广告", @"sb.cat.sponsor", YES),
        BPSwitch(@"无广告/自我推广", @"sb.cat.selfpromo", YES),
        BPSwitch(@"三连/点赞提醒", @"sb.cat.interaction", YES),
        BPSwitch(@"精彩时刻/重点", @"sb.cat.poi", YES),
        BPSwitch(@"过场/开场动画", @"sb.cat.intro", YES),
        BPSwitch(@"鸣谢/结束画面", @"sb.cat.outro", YES),
        BPSwitch(@"回顾/预告", @"sb.cat.preview", YES),
        BPSwitch(@"离题闲聊/玩笑", @"sb.cat.filler", YES),
        BPSwitch(@"音乐：非音乐部分", @"sb.cat.music_offtopic", YES),
        BPSwitch(@"前黑/后黑/填充", @"sb.cat.padding", YES),
        [BPSettingItem action:@"服务器地址（可选）" action:^{ BPEditString(@"空降助手服务器", BPKeySBServer); }],
        [BPSettingItem action:@"私人用户 ID" action:^{ BPEditString(@"私人用户 ID", BPKeySBUserID); }],
        [BPSettingItem action:@"空降助手诊断" action:^{
            UIViewController *top = BPTopViewController();
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"空降助手状态"
                                                                           message:[[BPSponsorBlock shared] statusText]
                                                                    preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
            [top presentViewController:alert animated:YES completion:nil];
        }],
    ]];

    BPSection *about = [BPSection title:@"关于" items:@[
        [BPSettingItem action:@"版本 0.1.0" action:^{}],
        [BPSettingItem action:@"BiliPlus · 原版 IPA + dylib" action:^{}],
    ]];
    about.footer = @"本工具仅用于个人学习与本地调试。";

    return @[ads, live, mine, cdn, sb, about];
}

void BPOpenBiliPlusSettings(void) {
    UIWindow *window = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)scene).windows) {
            if (w.isKeyWindow) { window = w; break; }
        }
        if (window) break;
    }
    if (!window) return;

    UIViewController *root = window.rootViewController;
    while (root.presentedViewController) root = root.presentedViewController;

    BPBiliPlusVC *vc = [[BPBiliPlusVC alloc] initWithSections:BPRootSections() title:@"BiliPlus"];
    if ([root isKindOfClass:[UINavigationController class]]) {
        [(UINavigationController *)root pushViewController:vc animated:YES];
    } else if (root.navigationController) {
        [root.navigationController pushViewController:vc animated:YES];
    } else {
        UINavigationController *wrap = [[UINavigationController alloc] initWithRootViewController:vc];
        [root presentViewController:wrap animated:YES completion:nil];
    }
}
