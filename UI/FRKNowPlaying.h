// FRKNowPlaying: the Now Playing screen of FRKAudioQueue. See docs/components/NowPlaying.md.
//
// Artwork on the left; title, artist, album, a progress bar and what's up next on the right, over the dimmed
// backdrop. Select / Play-Pause pause, a tap on Left/Right changes song and holding them seeks, Fwd/Rew skip,
// Down (or Select-hold) opens the queue: shuffle, repeat, stop, and every song to jump to. Menu goes back.
// When the queue runs out the screen closes itself; when playback failed it says why.

#import "UI/FRKScreen.h"
#import "Media/FRKAudioQueue.h"

@interface FRKNowPlaying : FRKScreen
// Starts playing items when first shown. items nil: just shows what is playing.
- (instancetype)initWithItems:(NSArray *)items index:(NSInteger)index shuffle:(BOOL)shuffle;
@property (nonatomic, copy) NSString *frkHint;          // line at the bottom; nil = default, @"" = none
- (void)frkShowQueue;                                    // the queue menu (Down); override to add your own rows
@end
