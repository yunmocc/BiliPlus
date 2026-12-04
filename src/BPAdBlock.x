#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "BPPreferences.h"

static BOOL BPAdsOn(NSString *key) {
    if (!BPBool(BPKeyAdMaster)) return NO;
    return BPBool(key);
}

static BOOL BPSplashOn(BOOL inHot) {
    if (!BPBool(BPKeyAdMaster)) return NO;
    return BPBool(inHot ? BPKeyAdSplashHot : BPKeyAdSplashCold);
}

static BOOL BPDictionaryIsAd(NSDictionary *dict) {
    if (![dict isKindOfClass:[NSDictionary class]]) return NO;

    id bbad = dict[@"bbad_model"];
    if ([bbad isKindOfClass:[NSDictionary class]] && [(NSDictionary *)bbad count]) return YES;

    id reason = dict[@"cm_reason_id"];
    if ([reason isKindOfClass:[NSString class]] && [(NSString *)reason length]) return YES;
    if ([reason isKindOfClass:[NSNumber class]] && [(NSNumber *)reason longLongValue] != 0) return YES;

    id adInfo = dict[@"ad_info"];
    if ([adInfo isKindOfClass:[NSDictionary class]] && [(NSDictionary *)adInfo count]) return YES;

    id cmMark = dict[@"cm_mark"];
    if ([cmMark isKindOfClass:[NSNumber class]] && [(NSNumber *)cmMark integerValue] != 0) return YES;

    id isAd = dict[@"is_ad"];
    if ([isAd isKindOfClass:[NSNumber class]] && [(NSNumber *)isAd boolValue]) return YES;

    id gotoValue = dict[@"card_goto"] ?: dict[@"goto"];
    if ([gotoValue isKindOfClass:[NSString class]]) {
        NSString *s = (NSString *)gotoValue;
        if ([s isEqualToString:@"ad"] || [s hasPrefix:@"ad_"]) return YES;
    }

    id cardType = dict[@"card_type"];
    if ([cardType isKindOfClass:[NSString class]]) {
        NSString *s = (NSString *)cardType;
        if ([s hasPrefix:@"cm_"] || [s hasPrefix:@"ad_"]) return YES;
    }
    return NO;
}

static BOOL BPModelIsAd(id object) {
    if (!object) return NO;
    if ([object isKindOfClass:[NSDictionary class]]) return BPDictionaryIsAd(object);

    NSString *className = NSStringFromClass([object class]);
    if ([className containsString:@"PegasusAd"] ||
        [className containsString:@"AdCard"] ||
        [className containsString:@"AdBaseModel"] ||
        [className containsString:@"AdSingleModel"] ||
        [className containsString:@"AdDoubleModel"]) {
        return YES;
    }

    @try {
        id bbad = [object valueForKey:@"bbad_model"];
        if (bbad && bbad != [NSNull null]) return YES;
        id reason = [object valueForKey:@"cm_reason_id"];
        if ([reason isKindOfClass:[NSString class]] && [(NSString *)reason length]) return YES;
    } @catch (NSException *e) {
        (void)e;
    }
    return NO;
}

%hook BFCSplashManager

- (id)showSplashWithStyle:(unsigned long long)style
                 delegate:(id)delegate
               launchFlag:(BOOL)launchFlag
                    inHot:(BOOL)inHot {
    if (BPSplashOn(inHot)) return nil;
    return %orig;
}

%end

%hook BFCBrandSplashDispatcher
- (id)getSplashVCWithDelegate:(id)delegate launchFlag:(BOOL)launchFlag inHot:(BOOL)inHot {
    if (BPSplashOn(inHot)) return nil;
    return %orig;
}
%end

%hook BFCBusinessSplashDispatcher
- (id)getSplashVCWithDelegate:(id)delegate launchFlag:(BOOL)launchFlag inHot:(BOOL)inHot {
    if (BPSplashOn(inHot)) return nil;
    return %orig;
}
%end

%hook BFCEventSplashDispatcher
- (id)getSplashVCWithDelegate:(id)delegate launchFlag:(BOOL)launchFlag inHot:(BOOL)inHot {
    if (BPSplashOn(inHot)) return nil;
    return %orig;
}
%end

%hook BBPgcPausedAdService
- (BOOL)shouldShowAdCard {
    if (BPAdsOn(BPKeyAdPause)) return NO;
    return %orig;
}
- (void)showCardIfNeed {
    if (BPAdsOn(BPKeyAdPause)) return;
    %orig;
}
%end

%hook BBAdInlineV2Controller
- (BOOL)canPlay {
    if (BPAdsOn(BPKeyAdInlinePlayer)) return NO;
    return %orig;
}
- (void)play {
    if (BPAdsOn(BPKeyAdInlinePlayer)) return;
    %orig;
}
%end

%hook BBHD2PhonePegasusMainVM

- (id)buildObjectsWithNewArray:(NSArray *)array clearOld:(BOOL)clearOld {
    if (!BPAdsOn(BPKeyAdFeed) || ![array isKindOfClass:[NSArray class]]) {
        return %orig;
    }

    NSMutableArray *filtered = [NSMutableArray arrayWithCapacity:array.count];
    for (id object in array) {
        if (!BPModelIsAd(object)) [filtered addObject:object];
    }
    if (filtered.count != array.count) {
        NSLog(@"[BiliPlus] feed ads removed: %lu -> %lu", (unsigned long)array.count, (unsigned long)filtered.count);
    }
    return %orig(filtered, clearOld);
}

%end

%hook BBLiveRoomCommonViewController
- (void)_addShoppingRecommendCardView:(id)view {
    if (BPAdsOn(BPKeyAdLiveShopping) || BPBool(BPKeyLiveShopping)) return;
    %orig;
}
- (void)_showShoppingRecommendViewWithInfo:(id)info completion:(id)completion {
    if (BPAdsOn(BPKeyAdLiveShopping) || BPBool(BPKeyLiveShopping)) return;
    %orig;
}
%end

%hook BBLiveVerticalCenterBar
- (void)addShoppingRecommendCardView:(id)view {
    if (BPAdsOn(BPKeyAdLiveShopping) || BPBool(BPKeyLiveShopping)) return;
    %orig;
}
- (void)_showShoppingRecommendViewWithInfo:(id)info completion:(id)completion {
    if (BPAdsOn(BPKeyAdLiveShopping) || BPBool(BPKeyLiveShopping)) return;
    %orig;
}
%end

static void BPHideAdView(UIView *view, BOOL hide) {
    if (!hide || !view) return;
    view.hidden = YES;
    view.alpha = 0;
}

%hook BBAdCardV3CellView
- (void)layoutSubviews { %orig; BPHideAdView((UIView *)self, BPAdsOn(BPKeyAdDetailRelated)); }
%end

%hook BBAdHDVideoInfoRelatesView
- (void)layoutSubviews { %orig; BPHideAdView((UIView *)self, BPAdsOn(BPKeyAdDetailRelated)); }
%end

%hook BBAdSearchView
- (void)layoutSubviews { %orig; BPHideAdView((UIView *)self, BPAdsOn(BPKeyAdSearch)); }
%end

%hook BBAdSearchBrandCell
- (void)layoutSubviews { %orig; BPHideAdView((UIView *)self, BPAdsOn(BPKeyAdSearch)); }
%end

%hook BBAdSearchEffectCell
- (void)layoutSubviews { %orig; BPHideAdView((UIView *)self, BPAdsOn(BPKeyAdSearch)); }
%end

%hook BBAdPGView
- (void)layoutSubviews { %orig; BPHideAdView((UIView *)self, BPAdsOn(BPKeyAdPgc)); }
%end

%hook BBAdPGEvenView
- (void)layoutSubviews { %orig; BPHideAdView((UIView *)self, BPAdsOn(BPKeyAdPgc)); }
%end

%hook BBAdStoryAdInfoContainer
- (void)layoutSubviews { %orig; BPHideAdView((UIView *)self, BPAdsOn(BPKeyAdStory)); }
%end

%hook BBAdPlayerAdPanelView
- (void)layoutSubviews { %orig; BPHideAdView((UIView *)self, BPAdsOn(BPKeyAdInlinePlayer)); }
%end

%hook BBAdPlayerAdListView
- (void)layoutSubviews { %orig; BPHideAdView((UIView *)self, BPAdsOn(BPKeyAdInlinePlayer)); }
%end

%hook BBAdLiveInlinePanelView
- (void)layoutSubviews { %orig; BPHideAdView((UIView *)self, BPAdsOn(BPKeyAdLive)); }
%end

%hook BBAdUserSpaceMallCard
- (void)layoutSubviews { %orig; BPHideAdView((UIView *)self, BPAdsOn(BPKeyAdMine)); }
%end

%hook BBHD2PhoneUserSpaceMallView
- (void)layoutSubviews { %orig; BPHideAdView((UIView *)self, BPAdsOn(BPKeyAdMine)); }
%end

%hook BBHD2PhoneUserSpaceHomeMallCell
- (void)layoutSubviews { %orig; BPHideAdView((UIView *)self, BPAdsOn(BPKeyAdMine)); }
%end
