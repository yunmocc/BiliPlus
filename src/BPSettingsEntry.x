#import <objc/runtime.h>
#import <objc/message.h>
#import "BPSettings.h"

@interface NSObject (BPSettingFactory)
- (id)arrowModelSettingWithTitle:(NSString *)title tapMethod:(NSString *)tapMethod;
@end

static void BPEntryOpen(id self, SEL _cmd) {
    BPOpenBiliPlusSettings();
}

static void BPEntryOpenArg(id self, SEL _cmd, id arg) {
    BPOpenBiliPlusSettings();
}

static BOOL BPArrayContainsBiliPlus(NSArray *array) {
    for (id object in array) {
        if ([object respondsToSelector:NSSelectorFromString(@"title")]) {
            NSString *title = [object valueForKey:@"title"];
            if ([title isEqualToString:@"BiliPlus"]) return YES;
        }
    }
    return NO;
}

%hook BBHD2PhoneSettingMainVM

- (id)getSettingDatas {
    id result = %orig;
    NSMutableArray *datas = nil;
    if ([result isKindOfClass:[NSMutableArray class]]) {
        datas = result;
    } else if ([result isKindOfClass:[NSArray class]]) {
        datas = [result mutableCopy];
    } else {
        datas = [NSMutableArray array];
    }

    if (BPArrayContainsBiliPlus(datas)) return datas;

    id model = nil;
    if ([(id)self respondsToSelector:@selector(arrowModelSettingWithTitle:tapMethod:)]) {
        model = [(id)self arrowModelSettingWithTitle:@"BiliPlus" tapMethod:@"bp_openBiliPlus"];
    }
    if (!model) return datas;

    // 官方设置可能是“数组的数组”，优先追加到最后一个 section。
    if (datas.count && [datas.lastObject isKindOfClass:[NSMutableArray class]]) {
        [datas.lastObject addObject:model];
    } else if (datas.count && [datas.lastObject isKindOfClass:[NSArray class]]) {
        NSMutableArray *last = [datas.lastObject mutableCopy];
        [last addObject:model];
        [datas replaceObjectAtIndex:datas.count - 1 withObject:last];
    } else {
        [datas addObject:model];
    }
    return datas;
}

%end

%ctor {
    BPRegisterDefaults();
    Class cls = objc_getClass("BBHD2PhoneSettingMainVM");
    if (cls) {
        class_addMethod(cls, NSSelectorFromString(@"bp_openBiliPlus"), (IMP)BPEntryOpen, "v@:");
        class_addMethod(cls, NSSelectorFromString(@"bp_openBiliPlus:"), (IMP)BPEntryOpenArg, "v@:@");
    }
}
