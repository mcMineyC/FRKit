// FRKListScreen: FRKBaseListScreen in the layout of the stock Settings screens (Apple TV Software 7.x): an
// icon tile on the left, the title over a sectioned list on the right. See docs/components/List.md.
// Use with +[FRKTheme settingsTheme] for the full stock look.

#import "UI/FRKBaseListScreen.h"

@interface FRKListScreen : FRKBaseListScreen
@property (nonatomic, copy) void (^frkOnBuildTile)(UIView *tile);   // draw the icon into the tile
- (void)frkBuildTile:(UIView *)tile;                                // subclass hook; default calls the block
@end
