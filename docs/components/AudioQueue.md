# FRKAudioQueue

Background music that outlives screens. A queue of items played one after another on AVPlayer, with
shuffle, repeat, previous/next, seeking, stall recovery, and skipping songs that won't play. It keeps
playing while the user browses. [FRKNowPlaying and FRKNowBar](NowPlaying.md) show it, and it publishes itself to
[FRKMediaCenter](MediaCenter.md), so other apps can too. Stop it when a video starts.

It knows nothing about your server. The items are any objects (your song records); three blocks connect it:

| Block | What it does |
|---|---|
| `frkResolver` | gives the stream URL for an item, asynchronously. `attempt` is 0, then 1, 2... after a playback failure, if you answered `retryable` YES. Use it to ask the server to convert the file the second time |
| `frkDescriber` | gives an `FRKMediaInfo`: title, artist, album, detail (e.g. the year), artwork URL, backdrop URL, duration |
| `frkOnEvent` | `FRKAudioStart`, `FRKAudioProgress` (every `frkReportInterval` seconds, and on pause and seek) and `FRKAudioStop` (the song is over or left; reported before the queue moves on). Report plays to your server here |

`frkPrepare` (optional) filters a new queue on `-play:index:shuffle:`, e.g. to drop videos from a playlist.

`#import "Media/FRKAudioQueue.h"` (or `FRKit.h`).

## Example

```objc
FRKAudioQueue *q = [FRKAudioQueue shared];
q.frkResolver = ^(FRKAudioQueue *queue, Song *song, NSInteger attempt, FRKAudioResolved done) {
    [MyServer streamFor:song transcode:attempt > 0 done:^(NSURL *url, NSString *error) {
        done(url, error, attempt == 0);          // retryable: try converting if the original fails
    }];
};
q.frkDescriber = ^FRKMediaInfo *(Song *song) {
    FRKMediaInfo *i = [[FRKMediaInfo alloc] init];
    i.title = song.name; i.artist = song.artist; i.album = song.album; i.artURL = song.coverURL;
    i.duration = song.seconds;
    return i;
};
q.frkOnEvent = ^(FRKAudioQueue *queue, FRKAudioEvent event, Song *song) { [MyServer report:event song:song at:queue.position]; };

[screen frkPush:[[FRKNowPlaying alloc] initWithItems:songs index:0 shuffle:NO]];   // starts playing
```

## Features

| Feature | Details |
|---|---|
| Queue | `-play:index:shuffle:` (index -1 with shuffle: random start), `-jumpTo:`, `-next`, `-previous` (restarts the song when more than 3 s in), `-stop` |
| Modes | `shuffle` keeps the current song and shuffles the rest; turning it off restores the order. `repeat`: `FRKRepeatOff`, `FRKRepeatAll` (reshuffles at the wrap when shuffling), `FRKRepeatOne` |
| State | `queue`, `index`, `current`, `active`, `paused`, `loading`, `position`, `duration`, `error` (why a song was skipped or playback stopped), `-upNext`, `-infoFor:` |
| Pause | `-togglePause`, `-pause`, `-resume`; pausing a song that is still loading makes it wait when it is ready |
| Changes | `FRKAudioQueueChanged` is posted on track, queue, mode and play-state changes |
| Failures | a failed song is retried through the resolver when it said `retryable`; otherwise it is skipped. Three failures in a row (or the end of the queue) stop playback with `error` set |
| Stall recovery | iOS 8's AVPlayer doesn't resume after a stall; the queue does. A stream that stops within 6 s of its end counts as finished |
| Sleep | holds off the box's background tasks while playing |
