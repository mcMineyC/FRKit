// FRKNowPlayingSources: everything that is playing on this Apple TV, one FRKNowBar per source, each with its own
// controls. See docs/components/NowPlaying.md.
//
// Up/Down choose a source; Play/Pause, Left/Right act on it; Select opens it. Below: whether several sources may
// play at once, and Pause All.

#import "UI/FRKScreen.h"

@interface FRKNowPlayingSources : FRKScreen
@property (nonatomic, copy) void (^frkOnChoose)(NSString *identifier);    // default: push FRKNowPlaying
@end
