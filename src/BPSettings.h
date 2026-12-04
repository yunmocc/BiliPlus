#import <UIKit/UIKit.h>
#import "BPPreferences.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, BPSettingItemType) {
    BPSettingItemTypeSwitch = 0,
    BPSettingItemTypeSubmenu,
    BPSettingItemTypeAction,
};

@interface BPSettingItem : NSObject
@property(nonatomic, copy) NSString *title;
@property(nonatomic, copy, nullable) NSString *subtitle;
@property(nonatomic, copy, nullable) NSString *key;
@property(nonatomic, assign) BPSettingItemType type;
@property(nonatomic, assign) BOOL defaultValue;
@property(nonatomic, copy, nullable) NSArray<BPSettingItem *> *children;
@property(nonatomic, copy, nullable) void (^action)(void);
+ (instancetype)switchItem:(NSString *)title key:(NSString *)key defaultValue:(BOOL)value;
+ (instancetype)submenu:(NSString *)title children:(NSArray<BPSettingItem *> *)children;
+ (instancetype)action:(NSString *)title action:(void (^)(void))action;
@end

@interface BPSection : NSObject
@property(nonatomic, copy) NSString *title;
@property(nonatomic, copy, nullable) NSString *footer;
@property(nonatomic, copy) NSArray<BPSettingItem *> *items;
+ (instancetype)title:(NSString *)title items:(NSArray<BPSettingItem *> *)items;
@end

@interface BPBiliPlusVC : UITableViewController
- (instancetype)initWithSections:(NSArray<BPSection *> *)sections title:(NSString *)title;
@end

FOUNDATION_EXPORT NSArray<BPSection *> *BPRootSections(void);
FOUNDATION_EXPORT void BPOpenBiliPlusSettings(void);

NS_ASSUME_NONNULL_END
