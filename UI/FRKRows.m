// FRKRows: the compact look of FRKList.

#import "FRKit.h"

@implementation FRKRows

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.frkRowHeight = FRKP(52);
        self.frkTextInset = FRKP(18);
        self.frkPadding = 0;
        self.frkValueWidth = 0.45;
        self.frkTitleFont = FRKFont(22);
        self.frkValueFont = FRKFont(20);
        self.frkHighlightInsets = UIEdgeInsetsMake(FRKP(3), 0, FRKP(3), 0);
    }
    return self;
}

- (NSInteger)frkCount { return self.frkItems.count; }

- (void)frkSetTitles:(NSArray *)titles values:(NSArray *)values {
    NSMutableArray *items = [NSMutableArray arrayWithCapacity:titles.count];
    for (NSUInteger i = 0; i < titles.count; i++) {
        FRKListItem *it = [[FRKListItem alloc] init];
        it.title = FRKString(titles[i]);
        it.value = i < values.count ? FRKString(values[i]) : @"";
        [items addObject:it];
    }
    self.frkItems = items;
}

- (void)frkMove:(NSInteger)index animated:(BOOL)animated { [self frkFocusIndex:index animated:animated]; }

@end
