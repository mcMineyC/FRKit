# FRKNowPlaying and FRKNowBar

The two views of [FRKAudioQueue](AudioQueue.md).

`FRKNowPlaying` is the Now Playing screen: artwork on the left; title, artist, album, a progress bar and the
next song on the right, over the dimmed backdrop. Select and Play/Pause pause. A tap on Left/Right changes
song; holding them seeks. Fwd/Rew skip. Down (or Select-hold) opens the queue menu: shuffle, repeat, stop,
and every song to jump to. When the queue runs out the screen closes itself; when playback failed it says why.

`FRKNowBar` is a full-width strip for a home screen: artwork (square, or 16:9 for a video), a kicker line,
title, subtitle, a time on the right, a progress bar, and a key hint while it has focus. It is a view, so the
screen decides when it has focus and forwards keys.

`#import "UI/FRKNowPlaying.h"`, `#import "UI/FRKNowBar.h"` (or `FRKit.h`).

## Example

```objc
// Start playing and show it (items nil: show what is already playing).
[screen frkPush:[[FRKNowPlaying alloc] initWithItems:songs index:0 shuffle:NO]];

// A bar on your home screen.
FRKNowBar *bar = [[FRKNowBar alloc] initWithFrame:CGRectMake(FRKP(60), FRKP(96), width, [FRKNowBar frkHeight])];
[root addSubview:bar];
if (![bar frkShowAudioQueue])                          // NO when nothing is playing
    [bar frkSetArt:video.stillURL wide:YES kicker:@"CONTINUE WATCHING" title:video.name subtitle:nil
              time:@"12:03 left" hint:@"Select: Resume" progress:0.4];
[bar setFrkLit:YES animated:YES];                      // has focus: outlined, hint shown
// In -frkKey:repeat: while the bar has focus:
if ([bar frkAudioKey:key repeat:isRepeat]) return YES; // Play/Pause pauses, Left/Right skip
```

## Features

| Feature | Details |
|---|---|
| Hint | `FRKNowPlaying.frkHint`: nil = default, @"" = none |
| Queue menu | `-frkShowQueue`; override to add rows |
| Bar refresh | call `-frkShowAudioQueue` from a 1 s timer and on `FRKAudioQueueChanged` |

JellyfinTV uses `FRKNowPlaying` as is and subclasses `FRKNowBar` to show the last video when no music plays.
