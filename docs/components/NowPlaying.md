# FRKNowPlaying, FRKNowPlayingView, FRKNowPlayingSources and FRKNowBar

The views of [FRKMediaCenter](MediaCenter.md). They work for any source of any app: an
[FRKAudioQueue](AudioQueue.md), an [FRKPlayer](Player.md), or an app's own engine.

`FRKNowPlaying` shows one source: artwork, title, artist, album, progress, where it comes from and what's next, over
a backdrop. With more than one source, a line at the top names them all.

| Button | Action |
|---|---|
| Select, Play/Pause | pause / play |
| Left / Right | previous / next; hold to seek |
| Up / Down | the source's volume, if it has one |
| Down (source without a volume), Play/Pause held | options: sources, open the app that plays, shuffle, repeat, stop, and the queue to jump to |
| Menu | back; playback goes on |

**From anywhere:** holding Play/Pause for half a second opens Now Playing over whatever is on screen, stock menus
included, or goes back to it if it is already open. Any one FRKit app that is installed provides this. Not over a
video player, nor on a screen that uses the hold itself (`-frkWantsHold:`). In code: `[FRKNowPlaying frkPresent]`.

The screen can open by itself when something starts playing: see
[Opening and closing](MediaCenter.md#opening-and-closing-now-playing). When its source ends, it moves on to another source that is playing, or closes. When playback failed it says
why.

`FRKNowPlayingView` is the content of that screen as a view, to embed in your own. Narrower than three quarters of the
screen it is compact (artwork, three lines, progress, clear background):

```objc
nowPlaying = [[FRKNowPlayingView alloc] initWithFrame:CGRectMake(FRKP(80), FRKP(420), FRKP(480), FRKP(210))];
nowPlaying.frkSource = source.identifier;              // empty while it has nothing to show
[screen.frkRoot addSubview:nowPlaying];
[nowPlaying frkStart];                                 // in -frkAppear:, and -frkStop in -frkDisappear:
// To control it, forward keys while it has focus: -frkKey:repeat:, -frkKeyUp:, -frkWantsRepeat:
```

The other way round, an app can put its own view into FRKit's screen: set `FRKMediaSource.frkMakeView`. It is used in
every app's Now Playing while your source is shown, gets `-frkStart` and `-frkStop`, and is offered the keys first.

`FRKNowPlayingSources` lists every source, each with its own controls: Up/Down choose one, Play/Pause and Left/Right
act on it, Select opens it, holding Play/Pause opens its app. Below them are "Play Several Sources at Once" and "Pause All".

`FRKNowBar` is a full-width strip for a home screen: artwork (square, or 16:9 for a video), a kicker line, title,
subtitle, a time on the right, a progress bar, and a key hint while it has focus. It is a view, so the screen
decides when it has focus and forwards keys.

`#import "UI/FRKNowPlaying.h"`, `"UI/FRKNowPlayingSources.h"`, `"UI/FRKNowBar.h"` (or `FRKit.h`).

## Example

```objc
// Start an FRKAudioQueue and show it (items nil: show what is already playing).
[screen frkPush:[[FRKNowPlaying alloc] initWithItems:songs index:0 shuffle:NO]];

// Show whatever is playing on the box, or one source.
[screen frkPush:[[FRKNowPlaying alloc] initWithSource:nil]];
// From the background: come to the front of the Apple TV UI, over any app.
[FRKNowPlaying frkPresentSource:source.identifier];

// A bar on your home screen.
FRKNowBar *bar = [[FRKNowBar alloc] initWithFrame:CGRectMake(FRKP(60), FRKP(96), width, [FRKNowBar frkHeight])];
[root addSubview:bar];
if (![bar frkShowAudioQueue])                          // NO when your queue is not playing
    [bar frkSetArt:video.stillURL wide:YES kicker:@"CONTINUE WATCHING" title:video.name subtitle:nil
              time:@"12:03 left" hint:@"Select: Resume" progress:0.4];
[bar setFrkLit:YES animated:YES];                      // has focus: outlined, hint shown
// In -frkKey:repeat: while the bar has focus:
if ([bar frkAudioKey:key repeat:isRepeat]) return YES; // Play/Pause pauses, Left/Right skip
```

## Features

| Feature | Details |
|---|---|
| Hint | `FRKNowPlaying.frkHint`: nil = made from what the source offers, @"" = none |
| Nothing playing | `frkEmptyText` (a block) gives the text; `frkClosesWhenDone` NO keeps the screen open when the source ends |
| Options menu | `-frkShowQueue`; override to add rows |
| Any source in the bar | `-frkShowSession:named:`; `named` adds the app's name |
| Bar refresh | call `-frkShowAudioQueue` or `-frkShowSession:named:` from a 1 s timer and on `FRKMediaChanged` |

JellyfinTV uses `FRKNowPlaying` as is and subclasses `FRKNowBar` to show the last video when no music plays.
SendspinTV and BluetoothTV
subclass `FRKNowPlaying` for its empty text, open it when music arrives, and embed the view in their own screens.
