# FRKDetailScreen

A detail page for one item: a dimmed backdrop, a poster, the title (up to two lines), a meta line, a tech
line, the synopsis, and a row of buttons. Left/Right move between buttons, Select presses one, Play/Pause
presses the first.

`#import "UI/FRKDetailScreen.h"` (or `FRKit.h`).

## Example

```objc
FRKDetailScreen *d = [[FRKDetailScreen alloc] init];
d.frkPosterSize = CGSizeMake(FRKP(400), FRKP(225));    // a 16:9 still; the default is a 280x420 poster
d.frkBackdropURL = movie.backdropURL;
d.frkPosterURL = movie.posterURL;
d.frkTitle = movie.name;
d.frkMeta = @"2019  ·  1h 52m  ·  PG-13";
d.frkTech = @"1080p H.264   ·   AAC stereo";
d.frkOverview = movie.overview;
d.frkButtons = @[
    [FRKDetailButton key:@"play" title:@"▶\uFE0E  Play" action:^{ Play(movie); }],
    [FRKDetailButton key:@"watched" title:@"Mark Watched" action:^{ Toggle(movie); }],
];
[screen frkPush:d];
```

## Features

| Feature | Details |
|---|---|
| Updates | change any property, then `-frkRender`. Setting `frkButtons` keeps focus on the button with the same key |
| Subclassing | override `-frkPress:` to handle buttons yourself |

JellyfinTV's item page (`JFDetail`) is a subclass.
