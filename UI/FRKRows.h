// FRKRows: FRKList with compact metrics (52 pt rows, 22 pt titles, full-width highlight), and the older
// titles/values API. It is the list of FRKMenu and FRKMediaListScreen. See docs/components/Rows.md.

#import "UI/FRKList.h"

@interface FRKRows : FRKList
- (void)frkSetTitles:(NSArray *)titles values:(NSArray *)values;   // one plain row per title
- (void)frkMove:(NSInteger)index animated:(BOOL)animated;            // to an index (clamped)
- (NSInteger)frkCount;
@end
