// FRKNowPlaying: the Now Playing screen, for any source in FRKMediaCenter. See docs/components/NowPlaying.md.
//
// Artwork on the left; title, artist, album, a progress bar, where it comes from and what's up next on the right,
// over a backdrop. It shows one source, of any app, and offers what that source can do:
// Select / Play-Pause pause, a tap on Left/Right changes track and holding them seeks, Fwd/Rew skip, Up/Down set
// the volume of a source that has one. Down (without a volume) or Select-hold opens the options: the other
// sources, playing several at once, shuffle, repeat, stop, and every queued song to jump to. Menu goes back.
//
// When its source ends the screen moves on to another one that is playing, or closes itself. When playback
// failed it says why.

#import "UI/FRKScreen.h"
#import "Media/FRKAudioQueue.h"

@interface FRKNowPlaying : FRKScreen
// identifier nil: whatever is playing on the box.
- (instancetype)initWithSource:(NSString *)identifier;
// For FRKAudioQueue: starts playing items when first shown. items nil: shows what the queue is playing, or else
// whatever is playing on the box.
- (instancetype)initWithItems:(NSArray *)items index:(NSInteger)index shuffle:(BOOL)shuffle;

// Brings Now Playing to the front of the Apple TV UI, showing this source. Reuses a Now Playing screen that is
// already in front, whichever app it belongs to.
+ (void)frkPresentSource:(NSString *)identifier;

@property (nonatomic, readonly, copy) NSString *frkSource;
- (void)frkShowSource:(NSString *)identifier;
@property (nonatomic) BOOL frkClosesWhenDone;           // YES: close when the source ends
@property (nonatomic, copy) NSString *(^frkEmptyText)(void);   // shown when nothing is playing
@property (nonatomic, copy) NSString *frkHint;          // line at the bottom; nil = default, @"" = none
- (void)frkShowQueue;                                    // the options menu; override to add your own rows
@end
