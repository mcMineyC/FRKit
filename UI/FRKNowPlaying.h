// FRKNowPlaying: the Now Playing screen, for any source in FRKMediaCenter. See docs/components/NowPlaying.md.
//
// Artwork on the left; title, artist, album, a progress bar, where it comes from and what's up next on the right,
// over a backdrop. It shows one source, of any app, and offers what that source can do:
// Select / Play-Pause pause, a tap on Left/Right changes track and holding them seeks, Fwd/Rew skip, Up/Down set
// the volume of a source that has one. Down (without a volume) or holding Play/Pause opens the options: the other
// sources, opening the app that plays, shuffle, repeat, stop, and every queued song to jump to. Menu goes back.
// FRKNowPlayingView is the same without the screen, to embed in yours.
//
// When its source ends the screen moves on to another one that is playing, or closes itself. When playback
// failed it says why.

#import "UI/FRKScreen.h"
#import "Media/FRKAudioQueue.h"
#import "UI/FRKNowPlayingView.h"

@interface FRKNowPlaying : FRKScreen
// identifier nil: whatever is playing on the box.
- (instancetype)initWithSource:(NSString *)identifier;
// For FRKAudioQueue: starts playing items when first shown. items nil: shows what the queue is playing, or else
// whatever is playing on the box.
- (instancetype)initWithItems:(NSArray *)items index:(NSInteger)index shuffle:(BOOL)shuffle;

// The user asked for it: brings Now Playing to the front of the Apple TV UI, showing this source. Reuses a Now
// Playing screen that is already in front, whichever app it belongs to.
+ (void)frkPresentSource:(NSString *)identifier;
// The same for whatever is playing on the box; goes back to a Now Playing screen that is already open. Holding
// Play/Pause anywhere in the Apple TV UI does this (see docs/components/NowPlaying.md).
+ (void)frkPresent;
// Something started playing by itself: the same, waking the screen, unless opening is inhibited now
// (FRKMediaCenter.openingInhibitor). NO = it won't open. -[FRKMediaSource frkOpen] also asks the source first.
+ (BOOL)frkOpenSource:(NSString *)identifier;
+ (void)frkCloseSource:(NSString *)identifier;           // closes the Now Playing screens that show it

@property (nonatomic, readonly, copy) NSString *frkSource;
- (void)frkShowSource:(NSString *)identifier;
@property (nonatomic) BOOL frkClosesWhenDone;           // YES: close when the source ends
@property (nonatomic, copy) NSString *(^frkEmptyText)(void);   // shown when nothing is playing
@property (nonatomic, copy) NSString *frkHint;          // line at the bottom; nil = default, @"" = none
- (void)frkShowQueue;                                    // the options menu; override to add your own rows
@end
