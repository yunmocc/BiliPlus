#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface BPSponsorSegment : NSObject
@property(nonatomic, assign) double start;
@property(nonatomic, assign) double end;
@property(nonatomic, copy) NSString *category;
@property(nonatomic, copy, nullable) NSString *UUID;
@end

@interface BPSponsorBlock : NSObject
+ (instancetype)shared;
- (void)setBVID:(NSString *)bvid;
- (void)handleTime:(double)time duration:(double)duration;
- (void)refreshProgressView:(UIView *)trackView;
- (NSString *)statusText;
@end

FOUNDATION_EXPORT NSString *BPSponsorCategoryName(NSString *category);
FOUNDATION_EXPORT UIColor *BPSponsorCategoryColor(NSString *category);
FOUNDATION_EXPORT void BPSponsorSeekTo(double time);

NS_ASSUME_NONNULL_END
