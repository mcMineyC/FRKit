// FRKBaseListScreen: the base of every list screen. See docs/components/List.md.
//
// A title, an FRKList and an optional footer, filled from FRKListItem objects. Up/Down move, Select runs the
// item's action (then the list is rebuilt, so values stay live), Play/Pause goes to -frkPlayPause:, Menu
// goes back. On its own it is a centered column. The subclasses are the same screen with another look:
//
//   FRKMenu             compact rows (FRKRows), centered: options and pickers
//   FRKListScreen   the stock Settings layout: icon tile on the left, title over the list on the right
//   FRKMediaListScreen  backdrop, artwork and details on the left, compact rows on the right
//
// For your own look, subclass and override the layout hooks; the keys, reloads and focus stay the same.

#import "UI/FRKScreen.h"
#import "UI/FRKList.h"

@interface FRKBaseListScreen : FRKScreen
- (instancetype)initWithTitle:(NSString *)title;
+ (instancetype)listWithTitle:(NSString *)title items:(NSArray *(^)(void))items;

@property (nonatomic, copy) NSString *frkTitle, *frkFooter;
@property (nonatomic, copy) NSArray *(^frkItemsBlock)(void);        // array of FRKListItem; runs on every reload
@property (nonatomic) NSInteger frkInitialIndex;                   // row to focus first (default 0); set before pushing
@property (nonatomic, copy) NSString *frkInitialKey;               // or the key of that row
@property (nonatomic, copy) void (^frkOnFocus)(FRKBaseListScreen *screen, FRKListItem *item);
@property (nonatomic, copy) BOOL (^frkOnPlayPause)(FRKBaseListScreen *screen, FRKListItem *item);   // YES = handled
@property (nonatomic, readonly) FRKList *frkList;                  // nil until built
@property (nonatomic, readonly) UILabel *frkTitleLabel, *frkFooterLabel;

// Rebuild the rows from -frkItems. Runs on every appear and after each selection; call it when your data
// changes (e.g. after a load). Focus stays on the same key.
- (void)frkReload;

// ---- behaviour hooks; the defaults call the blocks above ----
- (NSArray *)frkItems;
- (void)frkFocusChanged:(FRKListItem *)item;       // after moves and reloads (item may be nil)
- (void)frkSelect:(FRKListItem *)item;              // default: run item.action, then reload
- (BOOL)frkPlayPause:(FRKListItem *)item;           // default: frkOnPlayPause, else NO

// ---- layout hooks (called once, while building) ----
- (void)frkBuildBackground;                         // behind everything; default none
- (CGRect)frkTitleFrame;
- (UIFont *)frkTitleFont;
- (NSTextAlignment)frkTitleAlignment;
- (CGRect)frkListFrame;
- (FRKList *)frkMakeList:(CGRect)frame;             // default FRKList; FRKMenu and FRKMediaListScreen use FRKRows
- (CGRect)frkFooterFrame;
- (void)frkBuildSide;                               // anything else (tiles, artwork); default none
@end
