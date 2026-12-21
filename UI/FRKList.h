// FRKList and FRKListScreen: the sectioned list and page layout of the stock Settings screens.
// See docs/components/List.md. Use with -[FRKTheme useSettingsLook] for the full stock look.

#import "UI/FRKScreen.h"

@interface FRKListItem : NSObject
@property (nonatomic, copy) NSString *key, *title, *value;     // key identifies the row across updates
@property (nonatomic) BOOL header;              // section caption, never focused
@property (nonatomic) BOOL inert;               // shown dimmed, never focused
@property (nonatomic) BOOL chevron;             // opens another screen: ">" on the right, like the stock rows
@property (nonatomic, copy) void (^action)(void);
+ (FRKListItem *)header:(NSString *)title value:(NSString *)value;
+ (FRKListItem *)note:(NSString *)title;
+ (FRKListItem *)key:(NSString *)key title:(NSString *)title value:(NSString *)value action:(void (^)(void))action;
- (FRKListItem *)withChevron;
@end

@interface FRKList : UIView
@property (nonatomic, copy) NSArray *frkItems;  // array of FRKListItem; keeps focus on the same key across updates
@property (nonatomic, readonly) FRKListItem *frkFocusedItem;
- (void)frkMove:(NSInteger)delta;               // +1 / -1; skips headers and notes, stops at the ends
- (void)frkFocusKey:(NSString *)key;
@end

// An icon tile on the left, the title over a list on the right. Give it a block, or subclass and override
// -frkItems. The rows are rebuilt on every appear, after each selection, and by -frkReload.
@interface FRKListScreen : FRKScreen
- (instancetype)initWithTitle:(NSString *)title;
+ (instancetype)listWithTitle:(NSString *)title items:(NSArray *(^)(void))items;
@property (nonatomic, copy) NSString *frkTitle;
@property (nonatomic, copy) NSArray *(^frkItemsBlock)(void);    // array of FRKListItem
@property (nonatomic, copy) void (^frkOnBuildTile)(UIView *tile);   // draw the icon into the tile
@property (nonatomic, readonly) FRKList *frkList;               // nil until built
- (void)frkReload;

// Subclass hooks; the defaults call the blocks above.
- (NSArray *)frkItems;
- (void)frkBuildTile:(UIView *)tile;
@end
