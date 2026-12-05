#import "BPPreferences.h"

NSString *const BPDefaultsSuite = @"com.yunmocc.biliplus";

static NSUserDefaults *BPStore(void) {
    static NSUserDefaults *store;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        store = [[NSUserDefaults alloc] initWithSuiteName:BPDefaultsSuite];
        if (!store) store = [NSUserDefaults standardUserDefaults];
    });
    return store;
}

void BPRegisterDefaults(void) {
    NSDictionary *defaults = @{
        BPKeyAdMaster: @YES,
        BPKeyAdSplashCold: @YES,
        BPKeyAdSplashHot: @YES,
        BPKeyAdFeed: @YES,
        BPKeyAdDetailRelated: @YES,
        BPKeyAdInlinePlayer: @YES,
        BPKeyAdPause: @YES,
        BPKeyAdSearch: @YES,
        BPKeyAdPgc: @YES,
        BPKeyAdLive: @YES,
        BPKeyAdLiveShopping: @YES,
        BPKeyAdMine: @YES,
        BPKeyAdStory: @YES,
        BPKeyAdDeepClean: @YES,
        BPKeyAdPrivacyClean: @YES,
        BPKeyCDNEnabled: @YES,
        BPKeyCDNAuto: @YES,
        BPKeyCDNShowCurrent: @YES,
        BPKeyCDNPreferred: @"auto",
        BPKeySBEnabled: @YES,
        BPKeySBAutoSkip: @YES,
        BPKeySBShowButton: @YES,
        BPKeySBHideAfterSkip: @YES,
        BPKeySBMinDuration: @1.0,
        BPKeySBServer: @"https://bsbsb.top/api",
        @"sb.cat.sponsor": @YES,
        @"sb.cat.selfpromo": @YES,
        @"sb.cat.interaction": @YES,
        @"sb.cat.poi": @YES,
        @"sb.cat.intro": @YES,
        @"sb.cat.outro": @YES,
        @"sb.cat.preview": @YES,
        @"sb.cat.filler": @YES,
        @"sb.cat.music_offtopic": @YES,
        @"sb.cat.padding": @YES,
    };
    [BPStore() registerDefaults:defaults];
}

BOOL BPBool(NSString *key) {
    id value = [BPStore() objectForKey:key];
    if (value == nil) return NO;
    return [value boolValue];
}

void BPSetBool(NSString *key, BOOL value) {
    [BPStore() setBool:value forKey:key];
    [BPStore() synchronize];
}

NSString *BPString(NSString *key) {
    id value = [BPStore() objectForKey:key];
    return [value isKindOfClass:[NSString class]] ? value : nil;
}

void BPSetString(NSString *key, NSString *value) {
    if (value.length) [BPStore() setObject:value forKey:key];
    else [BPStore() removeObjectForKey:key];
    [BPStore() synchronize];
}

NSString *const BPKeyAdMaster = @"ad.master";
NSString *const BPKeyAdSplashCold = @"ad.splash.cold";
NSString *const BPKeyAdSplashHot = @"ad.splash.hot";
NSString *const BPKeyAdFeed = @"ad.feed";
NSString *const BPKeyAdDetailRelated = @"ad.detail.related";
NSString *const BPKeyAdInlinePlayer = @"ad.inline.player";
NSString *const BPKeyAdPause = @"ad.pause";
NSString *const BPKeyAdSearch = @"ad.search";
NSString *const BPKeyAdPgc = @"ad.pgc";
NSString *const BPKeyAdLive = @"ad.live";
NSString *const BPKeyAdLiveShopping = @"ad.live.shopping";
NSString *const BPKeyAdMine = @"ad.mine";
NSString *const BPKeyAdStory = @"ad.story";
NSString *const BPKeyAdDeepClean = @"ad.deep";
NSString *const BPKeyAdPrivacyClean = @"ad.privacy";

NSString *const BPKeyLiveRecommend = @"live.recommend";
NSString *const BPKeyLiveShopping = @"live.shopping";
NSString *const BPKeyLiveGift = @"live.gift";
NSString *const BPKeyLiveActivity = @"live.activity";
NSString *const BPKeyLiveTask = @"live.task";
NSString *const BPKeyLiveRank = @"live.rank";
NSString *const BPKeyLiveReserve = @"live.reserve";
NSString *const BPKeyLiveFans = @"live.fans";
NSString *const BPKeyLiveGuard = @"live.guard";
NSString *const BPKeyLivePK = @"live.pk";
NSString *const BPKeyLiveWatchTogether = @"live.together";
NSString *const BPKeyLiveEmotion = @"live.emotion";
NSString *const BPKeyLiveDanmakuSetting = @"live.danmaku.setting";
NSString *const BPKeyLiveLock = @"live.lock";
NSString *const BPKeyLiveSchedule = @"live.schedule";
NSString *const BPKeyLiveNetworkTip = @"live.network.tip";
NSString *const BPKeyLiveFollowCard = @"live.follow.card";
NSString *const BPKeyLiveRedPacket = @"live.redpacket";
NSString *const BPKeyLiveFreeGift = @"live.free.gift";

NSString *const BPKeyMineCreator = @"mine.creator";
NSString *const BPKeyMineUpload = @"mine.upload";
NSString *const BPKeyMineCreatorHome = @"mine.creator.home";
NSString *const BPKeyMineRecommendService = @"mine.recommend.service";
NSString *const BPKeyMineActivity = @"mine.activity";
NSString *const BPKeyMineGame = @"mine.game";
NSString *const BPKeyMineMall = @"mine.mall";
NSString *const BPKeyMineLive = @"mine.live";
NSString *const BPKeyMineClass = @"mine.class";
NSString *const BPKeyMineComic = @"mine.comic";
NSString *const BPKeyMineArticle = @"mine.article";

NSString *const BPKeyCDNEnabled = @"cdn.enabled";
NSString *const BPKeyCDNAuto = @"cdn.auto";
NSString *const BPKeyCDNShowCurrent = @"cdn.show.current";
NSString *const BPKeyCDNPreferred = @"cdn.preferred";

NSString *const BPKeySBEnabled = @"sb.enabled";
NSString *const BPKeySBAutoSkip = @"sb.auto.skip";
NSString *const BPKeySBShowButton = @"sb.show.button";
NSString *const BPKeySBHideAfterSkip = @"sb.hide.after.skip";
NSString *const BPKeySBMinDuration = @"sb.min.duration";
NSString *const BPKeySBServer = @"sb.server";
NSString *const BPKeySBUserID = @"sb.user.id";
