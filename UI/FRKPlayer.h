// FRKPlayer: full-screen video player on AVPlayer (VideoToolbox H.264 decode on the A5).
// See docs/components/Player.md.
//
// Give it a URL (a file, progressive MP4, or HLS playlist) and it plays it. It publishes
// itself to FRKMediaCenter as "<appname>.video" while it is open. Set frkShowsControls
// to NO to hide every on-screen control; the remote still works (Select/Play-Pause pauses, Left/Right
// seeks, Menu stops). Generic on purpose: no server API, no accounts.
//
// For a server-backed player, subclass it (JellyfinTV's JFPlayer does): override -frkResolveURL: to fetch the
// stream address when the player opens, -frkPlaybackFailed: to retry another way, and the report hooks
// (-frkReady, -frkProgress:, -frkStateChanged, -frkWillStop:) to tell the server what is playing.

#import "UI/FRKScreen.h"
#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>

@interface FRKPlayer : FRKScreen
- (instancetype)initWithURL:(NSURL *)url title:(NSString *)title subtitle:(NSString *)subtitle;

// ---- appearance -----------------------------------------------------------------
@property (nonatomic) BOOL frkShowsControls;               // YES. NO hides overlay, hint and state text
@property (nonatomic, copy) NSString *frkTitle, *frkSubtitle;
@property (nonatomic, strong) NSURL *frkArtURL;             // a 16:9 still for Now Playing (FRKMediaCenter); optional
@property (nonatomic, copy) NSString *frkHint;             // line under the bar; nil = default, @"" = none
@property (nonatomic) NSTimeInterval frkControlsTimeout;   // 5: seconds the controls stay up while playing

// ---- behaviour (set before pushing) ----------------------------------------------
@property (nonatomic) double frkStartSeconds;              // resume point
@property (nonatomic) BOOL frkAutoPlay;                    // YES: start when ready
@property (nonatomic) double frkSeekStep;                  // 10 seconds per press; holding accelerates
@property (nonatomic) BOOL frkKeepsScreenAwake;            // YES: hold off the screensaver while playing

// ---- state ----------------------------------------------------------------------
@property (nonatomic, readonly) double frkPosition;        // seconds (the seek target while seeking)
@property (nonatomic) double frkDuration;                  // set it if known in advance; the stream's own replaces it when ready
@property (nonatomic, readonly) BOOL frkPaused;
@property (nonatomic, readonly) BOOL frkStarted;           // ready and playing has begun
@property (nonatomic, readonly) BOOL frkHasEnded, frkHasFailed;

// ---- callbacks ------------------------------------------------------------------
@property (nonatomic, copy) void (^frkOnReady)(FRKPlayer *player, double duration);
@property (nonatomic, copy) void (^frkOnProgress)(FRKPlayer *player, double position, double duration, BOOL paused); // about twice a second
@property (nonatomic, copy) void (^frkOnEnd)(FRKPlayer *player);          // reached the end; default: pop
@property (nonatomic, copy) void (^frkOnError)(FRKPlayer *player, NSError *error);  // default: show a notice
@property (nonatomic, copy) void (^frkOnStop)(FRKPlayer *player, double position);  // popped
@property (nonatomic, copy) void (^frkOnOptions)(FRKPlayer *player);      // Down / Select-hold; default: show controls
@property (nonatomic, copy) void (^frkOnStateChange)(FRKPlayer *player);  // pause, resume, seek landed

// ---- control --------------------------------------------------------------------
- (void)frkPlay;
- (void)frkPause;
- (void)frkTogglePause;
- (void)frkSeekTo:(double)seconds;
- (void)frkSeekBy:(double)delta;
- (void)frkShowControls:(NSTimeInterval)seconds;           // no-op when frkShowsControls is NO
- (void)frkLoadURL:(NSURL *)url title:(NSString *)title subtitle:(NSString *)subtitle startSeconds:(double)start;
- (void)frkReopenAt:(double)seconds;                       // tear down and open again (resolving the URL again)
- (void)frkFinish;                                         // as if the end was reached: -frkEnded runs
- (void)frkFail:(NSError *)error;                          // stop, then frkOnError or a notice
- (void)frkFailWithMessage:(NSString *)message;            // stop and show "message / Press Menu to go back."

// ---- subclass hooks (the defaults call the blocks above) ---------------------------
// Find the stream address when the player opens (and on frkReopenAt:). Default: the URL given at init.
// Call done on the main queue; a nil URL with an error fails the player.
- (void)frkResolveURL:(void (^)(NSURL *url, NSError *error))done;
- (void)frkReady;                                          // started playing (after the jump to frkStartSeconds)
- (void)frkProgress:(double)position;                      // about twice a second while started
- (void)frkStateChanged;                                   // paused, resumed, a seek landed, or covered by a screen
- (void)frkEnded;                                          // frkOnEnd, else pop
- (void)frkPlaybackFailed:(NSError *)error;                // the stream failed; default -frkFail:
- (void)frkWillStop:(double)position;                      // popped (or torn down), before the player goes away
- (BOOL)frkHasOptions;                                     // frkOnOptions is set: Down / Select-hold open options
- (void)frkShowOptions;
@end
