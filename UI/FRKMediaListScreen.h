// FRKMediaListScreen: FRKBaseListScreen for media: a dimmed backdrop, a header at the top left, artwork and
// details (title, meta line, body text) in a column on the left, compact rows (FRKRows) on the right.
// See docs/components/MediaList.md.
//
// The details can stay fixed (an album: its cover and artist) or follow the focus (seasons and episodes:
// the focused row's artwork and synopsis). Call -frkShowArt:... from -frkFocusChanged: (or the frkOnFocus
// block) for the second; the screen waits a moment before redrawing, so holding Up/Down stays smooth.

#import "UI/FRKBaseListScreen.h"
#import "UI/FRKRows.h"

@interface FRKMediaListScreen : FRKBaseListScreen
// ---- look (set before pushing) ----
@property (nonatomic) CGFloat frkSideWidth;                 // 430: the details column
@property (nonatomic) CGFloat frkBackdropDim;               // 0.86: opacity of the background colour over the backdrop

// ---- content (any time) ----
@property (nonatomic, strong) NSURL *frkBackdropURL;
- (void)frkShowArt:(NSURL *)artURL size:(CGSize)size title:(NSString *)title meta:(NSString *)meta body:(NSString *)body;
// Same, after a short delay that a newer call cancels: use it for details that follow the focus.
- (void)frkShowArtSoon:(NSURL *)artURL size:(CGSize)size title:(NSString *)title meta:(NSString *)meta body:(NSString *)body;

@property (nonatomic, readonly) UIImageView *frkBackdropView, *frkArtView;
@property (nonatomic, readonly) UILabel *frkInfoTitle, *frkInfoMeta, *frkInfoBody;
@end
