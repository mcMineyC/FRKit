// FRKListScreen: the stock Settings look of FRKBaseListScreen.

#import "FRKit.h"

// Metrics measured on the stock Settings > General screen (1080p screenshot / 1.5 = 720p design points):
// icon tile 257 pt centered at (350, 360); list 553 wide from x 672; title 40 pt light.

@implementation FRKListScreen

- (CGRect)frkTitleFrame { return CGRectMake(FRKP(672), FRKP(32), FRKP(553), FRKP(56)); }
- (UIFont *)frkTitleFont { return FRKLightFont(40); }
- (CGRect)frkListFrame { return CGRectMake(FRKP(672), FRKP(84), FRKP(553), self.frkRoot.bounds.size.height - FRKP(100)); }
- (CGRect)frkFooterFrame { return CGRectZero; }

- (void)frkBuildSide {
    CGSize s = self.frkRoot.bounds.size;
    CGFloat tw = FRKP(257);
    UIView *tile = [[UIView alloc] initWithFrame:CGRectMake(FRKP(350) - tw / 2, s.height / 2 - tw / 2, tw, tw)];
    tile.backgroundColor = [FRKTheme shared].iconTile;
    tile.layer.cornerRadius = FRKP(54);
    [self.frkRoot addSubview:tile];
    [self frkBuildTile:tile];
}

- (void)frkBuildTile:(UIView *)tile { if (_frkOnBuildTile) _frkOnBuildTile(tile); }

@end
