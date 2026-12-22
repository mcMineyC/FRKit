// FRKNowPlayingView: the content of the Now Playing screen as a view, to embed in your own screens.
// See docs/components/NowPlaying.md.
//
// Full size it looks like FRKNowPlaying (which is this view on a screen). Narrower than three quarters of the
// screen it is compact: artwork, title, artist, album and progress on a clear background. It shows one source;
// call -frkStart when your screen appears and -frkStop when it disappears. It is a view: your screen decides
// when it has focus, and forwards the keys.

#import "UI/FRKScreen.h"
#import "Media/FRKMediaCenter.h"

@interface FRKNowPlayingView : UIView
@property (nonatomic, copy) NSString *frkSource;         // e.g. your FRKMediaSource's identifier
@property (nonatomic) BOOL frkFollowsOthers;             // move on to another app's source when this one ends; NO when compact
@property (nonatomic, readonly) BOOL frkCompact;
- (FRKMediaSession *)frkSession;                         // what it shows; nil = nothing (the view is empty)
- (void)frkStart;
- (void)frkStop;

@property (nonatomic, copy) void (^frkOnShow)(FRKMediaSession *session);         // on every change of what is shown
@property (nonatomic, copy) BOOL (^frkOnEmpty)(NSString *error, BOOL ended);     // YES: keep the last track up
@property (nonatomic, copy) void (^frkOnToast)(NSString *text);                  // e.g. [screen frkToast:text]
@property (nonatomic, copy) NSString *frkHint;           // full size: the line at the bottom; nil = default, @"" = none

// Play/Pause, Select, Left/Right (hold to seek) and Up/Down (volume). NO: not handled.
- (BOOL)frkKey:(FRKKey)key repeat:(BOOL)isRepeat;
- (void)frkKeyUp:(FRKKey)key;
- (BOOL)frkWantsRepeat:(FRKKey)key;
@end
