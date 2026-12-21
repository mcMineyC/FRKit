# FRKPlayer

A full-screen video player on AVPlayer (hardware H.264 decode through VideoToolbox on the A5). Give it a URL
(a file, a progressive MP4, or an HLS playlist) and it plays it. The on-screen controls are an overlay that
can be switched off with one boolean.

It is generic on purpose: no server API, no accounts. A server-backed player subclasses it and overrides the
hooks in [Subclassing](#subclassing); JellyfinTV's `JFPlayer` does that for PlaybackInfo, the transcode
fallback, progress reports and next-episode rollover.

`#import "UI/FRKPlayer.h"` (or `FRKit.h`). Gallery scenes: `player-controls`, `player-paused`,
`player-nocontrols`.

## Screenshots

| Controls shown | Paused at a resume point | Controls hidden |
|---|---|---|
| ![controls](../images/player-controls.png) | ![paused](../images/player-paused.png) | ![no controls](../images/player-nocontrols.png) |

The hardware video layer is not part of a screenshot, so the first two show the overlay over black. The
third is a decoded video frame grabbed with the debug channel's `vframe` command.

## Example

```objc
FRKPlayer *p = [[FRKPlayer alloc] initWithURL:url title:@"Bip Bop" subtitle:@"Demo stream"];

p.frkShowsControls = NO;          // NO hides every on-screen control; the remote still works
p.frkStartSeconds = 20;           // resume point
p.frkAutoPlay = YES;              // NO: wait for Select (the controls stay up while paused)
p.frkSeekStep = 10;               // seconds per Left/Right press; holding accelerates
p.frkControlsTimeout = 5;         // seconds the controls stay up while playing
p.frkHint = nil;                  // nil = default hint line, @"" = none

p.frkOnReady = ^(FRKPlayer *player, double duration) { };
p.frkOnProgress = ^(FRKPlayer *player, double position, double duration, BOOL paused) { /* save the position */ };
p.frkOnOptions = ^(FRKPlayer *player) { /* Down / Select-hold: push your options menu */ };
p.frkOnEnd = ^(FRKPlayer *player) { [player frkPop]; };                   // default is to pop as well
p.frkOnError = ^(FRKPlayer *player, NSError *error) { /* default: a notice on screen */ };
p.frkOnStop = ^(FRKPlayer *player, double position) { /* popped: remember where the user stopped */ };
[screen frkPush:p];

[p frkLoadURL:nextURL title:@"Episode 2" subtitle:nil startSeconds:0];   // swap to another item
```

## Features

| Feature | Details |
|---|---|
| Show or hide the controls | `frkShowsControls`, changeable while playing. NO: no overlay, hint or state text; Select/Play-Pause still pause, Left/Right still seek, Menu still stops |
| Overlay | title, subtitle, progress bar with a knob, elapsed and remaining time, a state word (Loading, Paused, Seeking, Finished) and a hint line, over a gradient. It shows when playback is ready, on Up, on a seek, on pause/play, and hides after `frkControlsTimeout` while playing |
| Transport | Select and Play/Pause toggle pause; Left/Right (and Rew/Fwd) seek by `frkSeekStep`, holding accelerates (3× after about 8 repeats, 6× after about 25) and the jump happens 0.7 s after the last press; Up shows the controls; Menu stops |
| Options | `frkOnOptions` runs on Down and Select-hold; without it, Down just shows the controls. Setting it adds "▼ Options" to the hint |
| Resume point | `frkStartSeconds` jumps there before playing |
| Autoplay | `frkAutoPlay` NO leaves it ready and paused |
| Programmatic control | `frkPlay`, `frkPause`, `frkTogglePause`, `frkSeekTo:`, `frkSeekBy:`, `frkShowControls:` |
| State | `frkPosition` (the seek target while seeking), `frkDuration`, `frkPaused`, `frkStarted` |
| Callbacks | ready, progress (about twice a second), end, error, stop, options |
| Pushed screens over the player | the player pauses while another screen is on top and resumes when it returns, if it was playing |
| Stall recovery | iOS 8's AVPlayer doesn't resume by itself after a stall; the player does. A stream that stops within 15 s of its end is treated as finished |
| Screensaver | held off while playing (`frkKeepsScreenAwake`, default YES) |
| Debug | when the debug channel is on, the `vframe` command writes the current decoded frame to `Caches/<prefix>vframe.jpg` |
| Helper | `FRKClockString(seconds)` formats 83 as "1:23" and 3725 as "1:02:05" |

## Notes

- Link `AVFoundation`, `CoreMedia` and `CoreVideo` (`framework.mk` adds them to `FRK_LDFLAGS`).
- Seeking needs a known duration, so it is ignored for streams that don't report one.
- The gallery plays a sample HLS stream. If it is unreachable, the player shows its error notice. To use your
  own, write a URL to `/var/mobile/Library/Caches/ExampleTV-video-url` on the Apple TV, or run
  `tools/capture-docs.sh <ip> --video <url>`.

## Subclassing

Every block above is called from a method, so a subclass can override the method instead. Call `super` to
keep the block working.

| Hook | When | Default |
|---|---|---|
| `-frkResolveURL:` | the player opens, and on `-frkReopenAt:` | the URL given at init. Call `done(url, nil)`, or `done(nil, error)` to fail. An answer for an older open is ignored |
| `-frkReady` | playing has started, after the jump to `frkStartSeconds` | `frkOnReady` |
| `-frkProgress:` | about twice a second while started | `frkOnProgress` |
| `-frkStateChanged` | paused, resumed, a seek landed, or a screen was pushed over the player | `frkOnStateChange` |
| `-frkPlaybackFailed:` | the stream failed | `-frkFail:`. Override to retry another way, e.g. `[self frkReopenAt:self.frkPosition]` |
| `-frkEnded` | the end was reached (or `-frkFinish`) | `frkOnEnd`, else pop |
| `-frkWillStop:` | popped or torn down, before the player goes away | none |
| `-frkHasOptions`, `-frkShowOptions` | Down / Select-hold | `frkOnOptions` |

Methods for subclasses: `-frkReopenAt:` (tear down and open again, resolving the URL again), `-frkFinish`,
`-frkFail:`, `-frkFailWithMessage:`. `frkDuration` is settable, for a duration known before the stream is
ready (the stream's own replaces it). `frkHasEnded` and `frkHasFailed` report the end and failure states.

```objc
@interface MyPlayer : FRKPlayer
@end

@implementation MyPlayer
- (void)frkResolveURL:(void (^)(NSURL *, NSError *))done {
    [MyServer askForStream:self.itemId done:^(NSURL *url, NSError *error) { done(url, error); }];
}
- (void)frkReady { [MyServer reportStart:self.itemId]; [super frkReady]; }
- (void)frkWillStop:(double)position { [MyServer reportStop:self.itemId at:position]; [super frkWillStop:position]; }
@end
```
