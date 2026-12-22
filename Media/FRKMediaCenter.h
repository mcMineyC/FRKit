// FRKMediaCenter: what is playing on this Apple TV, across every app. See docs/components/MediaCenter.md.
//
// AppleTV.app loads every appliance into one process, so apps can share a registry of what they are playing.
// An app publishes an FRKMediaSource per thing it plays (its music, its video); any app can list the sources
// and control them. FRKNowPlaying, FRKNowPlayingSources and FRKNowBar show them. Several sources can play at
// once, unless the user turned that off (FRKMediaCenter.allowsSeveral).
//
// FRKAudioQueue and FRKPlayer publish themselves. An app with its own engine publishes a source by hand.
//
// Each app has its own compiled copy of FRKit, possibly of another version. Only Foundation and UIKit objects
// and blocks cross between them, under the keys listed in FRKMediaCenter.m; never FRKit classes. New keys and
// commands may be added; existing ones must keep their meaning.
//
// Main thread, except for -frkChanged and the audio session functions, which are safe on any thread.

#import "Core/FRKCore.h"

typedef NS_ENUM(NSInteger, FRKRepeat) { FRKRepeatOff, FRKRepeatAll, FRKRepeatOne };

typedef NS_ENUM(NSInteger, FRKMediaState) { FRKMediaStopped, FRKMediaLoading, FRKMediaPlaying, FRKMediaPaused };

// The value that goes with a command is in the comment.
typedef NS_ENUM(NSInteger, FRKMediaCommand) {
    FRKMediaPlay = 0, FRKMediaPause = 1, FRKMediaNext = 2, FRKMediaPrevious = 3,
    FRKMediaStop = 4,
    FRKMediaSeek = 5,               // seconds from the start
    FRKMediaSetVolume = 6,          // 0...100
    FRKMediaSetMuted = 7,           // 0 or 1
    FRKMediaSetShuffle = 8,         // 0 or 1
    FRKMediaSetRepeat = 9,          // an FRKRepeat
    FRKMediaJumpTo = 10,            // index in the queue
};
#define FRKMediaMask(command) ((NSUInteger)1 << (command))

extern NSString *const FRKMediaChanged;     // main thread: a source of any app started, stopped or changed

// What the screens show for a track.
@interface FRKMediaInfo : NSObject
@property (nonatomic, copy) NSString *title, *artist, *album, *detail;   // detail: e.g. the year
@property (nonatomic, strong) NSURL *artURL, *backdropURL;               // artwork is drawn square (16:9 for video)
@property (nonatomic, copy) NSData *artworkData;                         // an encoded image, instead of artURL
@property (nonatomic) double duration;                                   // seconds, if known before playing
@end

// The state of one source at one moment.
@interface FRKMediaStatus : NSObject
@property (nonatomic, strong) FRKMediaInfo *info;
@property (nonatomic) FRKMediaState state;               // Stopped only makes sense with an error
@property (nonatomic) BOOL video;
@property (nonatomic) double position, duration;         // seconds; position -1 and duration 0 = unknown
@property (nonatomic) NSInteger index, count;            // place in the queue; count 0 = no queue
@property (nonatomic) NSInteger volume;                  // the source's own volume, 0...100; -1 (default) = none
@property (nonatomic) BOOL muted, shuffle;
@property (nonatomic) FRKRepeat repeat;
@property (nonatomic) NSUInteger commands;               // FRKMediaMask(...) | ...: what works right now
@property (nonatomic, copy) NSString *origin;            // where it comes from, e.g. "From Music Assistant"
@property (nonatomic, copy) NSString *upNext, *error;
@property (nonatomic, strong) UIColor *tint, *accent;    // colours that go with the artwork; optional
@end

// ---- publishing ----------------------------------------------------------------
@interface FRKMediaSource : NSObject
// kind tells an app's sources apart, e.g. @"music". The identifier is "<appname>.<kind>".
- (instancetype)initWithKind:(NSString *)kind;
@property (nonatomic, readonly, copy) NSString *identifier;
@property (nonatomic, copy) NSString *name;                                  // default FRKConfig.displayName
@property (nonatomic, copy) FRKMediaStatus *(^frkStatus)(void);              // asked whenever it is shown; nil = nothing playing
@property (nonatomic, copy) void (^frkCommand)(FRKMediaCommand command, double value);
@property (nonatomic, copy) NSArray *(^frkQueue)(void);                      // optional: a line of text per queued track
// Optional: a view of your own for the Now Playing screen (any app's), instead of FRKit's. It is told -frkStart and
// -frkStop, and offered the keys through -frkKey:repeat: and -frkKeyUp: (as in FRKNowPlayingView), if it has them.
@property (nonatomic, copy) UIView *(^frkMakeView)(CGRect frame);

// ---- the Now Playing screen: FRKit opens and closes it ----
// YES: it opens when this source starts to play, and again after a pause of frkReopenAfter seconds or when another
// track starts from a pause. Not while opening is inhibited (see FRKMediaCenter). It closes when the source ends.
@property (nonatomic) BOOL frkOpensNowPlaying;                               // default NO
@property (nonatomic) NSTimeInterval frkReopenAfter;                         // default 10
@property (nonatomic, copy) BOOL (^frkShouldOpen)(void);                     // asked first, e.g. a user setting; NO = don't
@property (nonatomic, copy) void (^frkOnOpen)(void);                         // this source is on a Now Playing screen
@property (nonatomic, copy) void (^frkOnClose)(BOOL byUser);                 // no longer; byUser: Menu was pressed
- (BOOL)frkOpen;                                         // hint: worth showing now. NO = it won't open
- (void)frkClose;                                        // hint: nothing worth showing any more

// Call it on every change of track or play state (not for the position). The first call registers the source.
- (void)frkChanged;
- (void)frkRemove;                                       // for sources that go away; it may be published again
@end

// ---- showing and controlling ---------------------------------------------------
@interface FRKMediaSession : NSObject                    // a source of any app, as it was when you asked
@property (nonatomic, readonly, copy) NSString *identifier, *name;
@property (nonatomic, readonly, strong) FRKMediaStatus *status;
@property (nonatomic, readonly) BOOL active;             // playing or loading
- (NSArray *)queue;                                      // strings; empty if the source has no queue
- (BOOL)can:(FRKMediaCommand)command;
- (BOOL)send:(FRKMediaCommand)command value:(double)value;   // NO when the source doesn't offer it
- (BOOL)togglePause;
- (void)openApp;                                         // brings the app that plays it to the front
- (UIView *)makeView:(CGRect)frame;                      // the source's own view, or nil
@end

@interface FRKMediaCenter : NSObject
+ (NSArray *)sessions;                                   // FRKMediaSession: playing or paused, newest first
+ (FRKMediaSession *)session:(NSString *)identifier;     // nil when it has nothing to show
+ (FRKMediaSession *)current;                            // the one that started playing last; paused ones come after
+ (void)pauseAllExcept:(NSString *)identifier;           // nil: every one
// YES (default): sources play together. NO: starting one pauses the others. One setting for all apps, kept.
@property (class, nonatomic) BOOL allowsSeveral;

// ---- keeping Now Playing from opening by itself ----
// Automatic: while a screen of an FRKit app is open, unless that app set FRKConfig.inhibitsNowPlaying to NO, and over
// the stock video players. FRKPlayer always inhibits. For anything else, name an owner and let go when done.
// What the user asks for always opens.
+ (void)inhibitOpening:(NSString *)owner;
+ (void)allowOpening:(NSString *)owner;
+ (NSString *)openingInhibitor;                          // why it wouldn't open now (for the log); nil = it would

// For FRKit itself.
+ (void)frkRegisterApp;                                  // by FRKRuntimeStart
+ (void)frkScreenOf:(NSString *)identifier opened:(BOOL)opened byUser:(BOOL)byUser;
@end

// ---- the shared audio session ----------------------------------------------------
// All apps share AppleTV.app's AVAudioSession; deactivating it silences everyone. Use these instead of
// -setActive:. The session is deactivated when the last owner lets go. owner: any unique name.
void FRKAudioSessionHold(NSString *owner);
void FRKAudioSessionRelease(NSString *owner);
