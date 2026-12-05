#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface BPMediaRegistry : NSObject
@property(nonatomic, copy, nullable) NSString *videoHost;
@property(nonatomic, copy, nullable) NSString *audioHost;
@property(nonatomic, copy, nullable) NSString *videoURL;
@property(nonatomic, copy, nullable) NSString *audioURL;
@property(nonatomic, copy, nullable) NSArray<NSString *> *videoURLs;
@property(nonatomic, copy, nullable) NSArray<NSString *> *audioURLs;
@property(nonatomic, copy, nullable) NSString *bvid;
+ (instancetype)shared;
- (void)capturePlayerItem:(id)item;
- (NSString *)infoText;
@end

FOUNDATION_EXPORT void BPRunCDNSpeedTest(void);
FOUNDATION_EXPORT void BPShowPlaybackInfo(void);
FOUNDATION_EXPORT UIViewController *BPTopViewController(void);

NS_ASSUME_NONNULL_END
