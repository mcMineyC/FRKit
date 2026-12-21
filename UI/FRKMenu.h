// FRKMenu: option list for settings and pickers: FRKBaseListScreen with compact rows. See docs/components/Menu.md.
// The items block runs on every appear and after each selection, so rows can show live values.

#import "UI/FRKBaseListScreen.h"
#import "UI/FRKRows.h"

// An FRKListItem made from a title, a value and an action.
@interface FRKMenuItem : FRKListItem
+ (FRKMenuItem *)title:(NSString *)title value:(NSString *)value action:(void (^)(void))action;
@end

@interface FRKMenu : FRKBaseListScreen
+ (instancetype)menuWithTitle:(NSString *)title items:(NSArray *(^)(void))items;
@property (nonatomic) NSInteger frkFocus;                       // initial row; set before pushing (= frkInitialIndex)
@end
