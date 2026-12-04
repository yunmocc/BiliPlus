#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString *const BPDefaultsSuite;
FOUNDATION_EXPORT void BPRegisterDefaults(void);
FOUNDATION_EXPORT BOOL BPBool(NSString *key);
FOUNDATION_EXPORT void BPSetBool(NSString *key, BOOL value);
FOUNDATION_EXPORT NSString *_Nullable BPString(NSString *key);
FOUNDATION_EXPORT void BPSetString(NSString *key, NSString *_Nullable value);

// Advertisement keys
FOUNDATION_EXPORT NSString *const BPKeyAdMaster;
FOUNDATION_EXPORT NSString *const BPKeyAdSplashCold;
FOUNDATION_EXPORT NSString *const BPKeyAdSplashHot;
FOUNDATION_EXPORT NSString *const BPKeyAdFeed;
FOUNDATION_EXPORT NSString *const BPKeyAdDetailRelated;
FOUNDATION_EXPORT NSString *const BPKeyAdInlinePlayer;
FOUNDATION_EXPORT NSString *const BPKeyAdPause;
FOUNDATION_EXPORT NSString *const BPKeyAdSearch;
FOUNDATION_EXPORT NSString *const BPKeyAdPgc;
FOUNDATION_EXPORT NSString *const BPKeyAdLive;
FOUNDATION_EXPORT NSString *const BPKeyAdLiveShopping;
FOUNDATION_EXPORT NSString *const BPKeyAdMine;
FOUNDATION_EXPORT NSString *const BPKeyAdStory;
FOUNDATION_EXPORT NSString *const BPKeyAdDeepClean;
FOUNDATION_EXPORT NSString *const BPKeyAdPrivacyClean;

// Live UI keys
FOUNDATION_EXPORT NSString *const BPKeyLiveRecommend;
FOUNDATION_EXPORT NSString *const BPKeyLiveShopping;
FOUNDATION_EXPORT NSString *const BPKeyLiveGift;
FOUNDATION_EXPORT NSString *const BPKeyLiveActivity;
FOUNDATION_EXPORT NSString *const BPKeyLiveTask;
FOUNDATION_EXPORT NSString *const BPKeyLiveRank;
FOUNDATION_EXPORT NSString *const BPKeyLiveReserve;
FOUNDATION_EXPORT NSString *const BPKeyLiveFans;
FOUNDATION_EXPORT NSString *const BPKeyLiveGuard;
FOUNDATION_EXPORT NSString *const BPKeyLivePK;
FOUNDATION_EXPORT NSString *const BPKeyLiveWatchTogether;
FOUNDATION_EXPORT NSString *const BPKeyLiveEmotion;
FOUNDATION_EXPORT NSString *const BPKeyLiveDanmakuSetting;
FOUNDATION_EXPORT NSString *const BPKeyLiveLock;
FOUNDATION_EXPORT NSString *const BPKeyLiveSchedule;
FOUNDATION_EXPORT NSString *const BPKeyLiveNetworkTip;
FOUNDATION_EXPORT NSString *const BPKeyLiveFollowCard;
FOUNDATION_EXPORT NSString *const BPKeyLiveRedPacket;
FOUNDATION_EXPORT NSString *const BPKeyLiveFreeGift;

// My page keys
FOUNDATION_EXPORT NSString *const BPKeyMineCreator;
FOUNDATION_EXPORT NSString *const BPKeyMineUpload;
FOUNDATION_EXPORT NSString *const BPKeyMineCreatorHome;
FOUNDATION_EXPORT NSString *const BPKeyMineRecommendService;
FOUNDATION_EXPORT NSString *const BPKeyMineActivity;
FOUNDATION_EXPORT NSString *const BPKeyMineGame;
FOUNDATION_EXPORT NSString *const BPKeyMineMall;
FOUNDATION_EXPORT NSString *const BPKeyMineLive;
FOUNDATION_EXPORT NSString *const BPKeyMineClass;
FOUNDATION_EXPORT NSString *const BPKeyMineComic;
FOUNDATION_EXPORT NSString *const BPKeyMineArticle;

// CDN keys
FOUNDATION_EXPORT NSString *const BPKeyCDNEnabled;
FOUNDATION_EXPORT NSString *const BPKeyCDNAuto;
FOUNDATION_EXPORT NSString *const BPKeyCDNShowCurrent;
FOUNDATION_EXPORT NSString *const BPKeyCDNPreferred;

// SponsorBlock keys
FOUNDATION_EXPORT NSString *const BPKeySBEnabled;
FOUNDATION_EXPORT NSString *const BPKeySBAutoSkip;
FOUNDATION_EXPORT NSString *const BPKeySBShowButton;
FOUNDATION_EXPORT NSString *const BPKeySBHideAfterSkip;
FOUNDATION_EXPORT NSString *const BPKeySBMinDuration;
FOUNDATION_EXPORT NSString *const BPKeySBServer;
FOUNDATION_EXPORT NSString *const BPKeySBUserID;

NS_ASSUME_NONNULL_END
