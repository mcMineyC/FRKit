// FRKList: the list widget every list in FRKit is built on. See docs/components/List.md.
//
// A vertical list of FRKListItem rows (titles, values, section headers, notes, chevrons) with the theme's
// focus and scrolling. Its metrics are properties, so one widget covers every look: the defaults are the
// stock Settings metrics; FRKRows is a subclass with the compact metrics of FRKMenu and the media lists.
// It does not handle keys: a screen moves it (FRKBaseListScreen and its subclasses do).

#import "UI/FRKScreen.h"

@interface FRKListItem : NSObject
@property (nonatomic, copy) NSString *key, *title, *value;     // key identifies the row across updates
@property (nonatomic) BOOL header;              // section caption, never focused
@property (nonatomic) BOOL inert;               // shown dimmed, never focused
@property (nonatomic) BOOL chevron;             // opens another screen: ">" on the right, like the stock rows
@property (nonatomic, strong) id object;        // anything: the model object behind the row
@property (nonatomic, copy) void (^action)(void);
+ (instancetype)header:(NSString *)title value:(NSString *)value;
+ (instancetype)note:(NSString *)title;
+ (instancetype)key:(NSString *)key title:(NSString *)title value:(NSString *)value action:(void (^)(void))action;
- (instancetype)withChevron;
- (BOOL)focusable;                              // not a header and not inert
@end

@interface FRKList : UIView
// ---- style (set before frkItems; the defaults are the stock Settings metrics) ----
@property (nonatomic) CGFloat frkRowHeight;             // 53
@property (nonatomic) CGFloat frkHeaderHeight;          // 50
@property (nonatomic) CGFloat frkTextInset;             // 31: title from the left, value from the right
@property (nonatomic) CGFloat frkPadding;               // 10: space above the first and below the last row
@property (nonatomic) CGFloat frkValueWidth;            // 0.5: widest a value may be, as a fraction of the width
@property (nonatomic, strong) UIFont *frkTitleFont, *frkValueFont;     // 25 and 19 pt
@property (nonatomic) UIEdgeInsets frkHighlightInsets;  // focus highlight inside the row rect: {-1.5, 4, -1.5, 4}

// ---- content and focus ----
@property (nonatomic, copy) NSArray *frkItems;  // array of FRKListItem; keeps focus on the same key across updates
@property (nonatomic) NSInteger frkIndex;       // index of the focused item in frkItems (-1 = none)
@property (nonatomic, readonly) FRKListItem *frkFocusedItem;
@property (nonatomic, copy) void (^frkOnFocus)(FRKList *list, FRKListItem *item);  // after a move or a focus change
- (BOOL)frkMove:(NSInteger)delta;               // +1 / -1; skips headers and notes, stops at the ends. NO = didn't move
- (void)frkFocusKey:(NSString *)key;
- (void)frkFocusIndex:(NSInteger)index animated:(BOOL)animated;
@end
