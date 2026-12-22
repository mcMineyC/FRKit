# FRKMediaCenter

What is playing on this Apple TV, across every app. AppleTV.app loads all appliances into one process, so they
can share a registry: each app publishes what it plays, and any app can show and control all of it.
[FRKNowPlaying, FRKNowPlayingSources and FRKNowBar](NowPlaying.md) are the views.

`#import "Media/FRKMediaCenter.h"` (or `FRKit.h`).

## Publishing

`FRKAudioQueue` and `FRKPlayer` publish themselves, as `<appname>.music` and `<appname>.video`. Set
`FRKConfig.displayName` to the name people know your app by, and `FRKPlayer.frkArtURL` to a 16:9 still.

An app with its own engine publishes a source by hand (SendspinTV does). Keep a strong reference to it:

```objc
source = [[FRKMediaSource alloc] initWithKind:@"music"];
source.frkStatus = ^FRKMediaStatus *{                  // asked whenever it is shown
    if (!engine.track) return nil;                     // nothing playing
    FRKMediaStatus *s = [[FRKMediaStatus alloc] init];
    s.info.title = engine.track.name;
    s.info.artist = engine.track.artist;
    s.info.artURL = engine.track.coverURL;             // or artworkData
    s.state = engine.paused ? FRKMediaPaused : FRKMediaPlaying;
    s.position = engine.position;                      // always live: no need to report it
    s.duration = engine.duration;
    s.commands = FRKMediaMask(FRKMediaPlay) | FRKMediaMask(FRKMediaPause) | FRKMediaMask(FRKMediaNext);
    return s;
};
source.frkCommand = ^(FRKMediaCommand command, double value) {
    if (command == FRKMediaPlay) [engine play];
    else if (command == FRKMediaPause) [engine pause];
    else if (command == FRKMediaNext) [engine next];
};
[source frkChanged];                                   // now, and on every change of track or play state
```

The screens offer only what is in `commands`. A source with `FRKMediaSetVolume` gets Up/Down as volume keys.

## Showing and controlling

```objc
for (FRKMediaSession *s in [FRKMediaCenter sessions]) NSLog(@"%@: %@", s.name, s.status.info.title);
[[FRKMediaCenter current] togglePause];
[[FRKMediaCenter session:@"sendspintv.music"] send:FRKMediaSetVolume value:30];
```

A session is a snapshot: ask again on `FRKMediaChanged`, or from a timer for the position.

## Several sources at once

Sources are independent, and by default they play together. The user can turn that off (Now Playing, options,
Sources, "Play Several Sources at Once"). Then starting one source pauses the others that offer
`FRKMediaPause`. `FRKMediaCenter.allowsSeveral` is one setting for every app, kept in
`Library/Preferences/org.frkit.media.plist`.

All apps also share one `AVAudioSession`, and deactivating it silences everyone. Never call `-setActive:`
yourself: use `FRKAudioSessionHold(owner)` and `FRKAudioSessionRelease(owner)`. The session is deactivated when the
last owner lets go.

## Compatibility between apps

Every app has its own compiled copy of FRKit, maybe of another version. So the registry holds only Foundation and
UIKit objects and blocks; its layout is at the top of `FRKMediaCenter.m`. Add keys and commands, but never change
the meaning or number of an existing one, and never put an FRKit object in it.

A daemon in another process (btsink, for example) cannot publish. Its appliance does that for it.
