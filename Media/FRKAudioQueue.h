// FRKAudioQueue: background music playback that outlives screens. See docs/components/AudioQueue.md.
//
// A queue of items (any objects: your song records) played one after another on AVPlayer, with shuffle,
// repeat, previous/next, seeking, stall recovery, and skipping songs that won't play. It keeps playing while
// the user browses; FRKNowPlaying and FRKNowBar show it. Starting a video should stop it (-stop).
//
// It knows nothing about your server. Give it:
//   resolver   the stream URL for an item (async). `attempt` is 0, then 1, 2... after a playback failure if
//              you said the URL was retryable, so a second attempt can ask the server to convert instead.
//   describer  title, artist, album and artwork of an item, for the screens.
//   onEvent    Start / Progress (every 10 s and on pause and seek) / Stop (a song is over or left): report
//              plays to your server here.

#import "Core/FRKCore.h"

typedef NS_ENUM(NSInteger, FRKRepeat) { FRKRepeatOff, FRKRepeatAll, FRKRepeatOne };
typedef NS_ENUM(NSInteger, FRKAudioEvent) { FRKAudioStart, FRKAudioProgress, FRKAudioStop };

extern NSString *const FRKAudioQueueChanged;     // posted on track, queue or play-state changes

// What the screens show for an item.
@interface FRKMediaInfo : NSObject
@property (nonatomic, copy) NSString *title, *artist, *album, *detail;   // detail: e.g. the year
@property (nonatomic, strong) NSURL *artURL, *backdropURL;               // artwork is drawn square
@property (nonatomic) double duration;                                   // seconds, if known before playing
@end

@class FRKAudioQueue;
typedef void (^FRKAudioResolved)(NSURL *url, NSString *error, BOOL retryable);

@interface FRKAudioQueue : NSObject
+ (FRKAudioQueue *)shared;

// ---- configuration (set once, e.g. at start-up) ----
@property (nonatomic, copy) void (^frkResolver)(FRKAudioQueue *queue, id item, NSInteger attempt, FRKAudioResolved done);
@property (nonatomic, copy) FRKMediaInfo *(^frkDescriber)(id item);
@property (nonatomic, copy) void (^frkOnEvent)(FRKAudioQueue *queue, FRKAudioEvent event, id item);
@property (nonatomic, copy) NSArray *(^frkPrepare)(NSArray *items);   // filter a new queue (e.g. drop videos); runs on -play:
@property (nonatomic) NSTimeInterval frkReportInterval;               // 10: seconds between Progress events

// ---- state ----
@property (nonatomic, readonly) NSArray *queue;
@property (nonatomic, readonly) NSInteger index;
@property (nonatomic, readonly) id current;              // nil when stopped
@property (nonatomic, readonly) BOOL active, paused, loading;
@property (nonatomic) BOOL shuffle;
@property (nonatomic) FRKRepeat repeat;
@property (nonatomic, readonly) double position, duration;
@property (nonatomic, readonly, copy) NSString *error;   // why the last song was skipped or playback stopped
- (FRKMediaInfo *)infoFor:(id)item;                      // the describer's answer, never nil
- (id)upNext;                                            // the song after this one, if any

// ---- control ----
- (void)play:(NSArray *)items index:(NSInteger)index shuffle:(BOOL)shuffle;   // index -1 with shuffle: random start
- (void)togglePause;
- (void)next;
- (void)previous;                                        // restarts the song when more than 3 s in
- (void)jumpTo:(NSInteger)index;
- (void)seekTo:(double)seconds;
- (void)stop;
@end
