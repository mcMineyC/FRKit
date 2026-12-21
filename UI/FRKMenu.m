// FRKMenu: FRKBaseListScreen with FRKRows, centered.

#import "FRKit.h"

@implementation FRKMenuItem
+ (FRKMenuItem *)title:(NSString *)title value:(NSString *)value action:(void (^)(void))action {
    FRKMenuItem *i = [[FRKMenuItem alloc] init];
    i.title = title ?: @""; i.value = value ?: @""; i.action = action;
    return i;
}
@end

@implementation FRKMenu

+ (instancetype)menuWithTitle:(NSString *)title items:(NSArray *(^)(void))items { return [self listWithTitle:title items:items]; }

- (NSInteger)frkFocus { return self.frkInitialIndex; }
- (void)setFrkFocus:(NSInteger)focus { self.frkInitialIndex = focus; }

- (FRKList *)frkMakeList:(CGRect)frame { return [[FRKRows alloc] initWithFrame:frame]; }

@end
