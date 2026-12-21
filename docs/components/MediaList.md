# FRKMediaListScreen

A list screen for the children of a media item: a dimmed backdrop, a header at the top left, artwork and
details (title, meta line, body text) in a column on the left, and compact rows (`FRKRows`) on the right.
It is an `FRKBaseListScreen` subclass, so the rows, keys and reloads work as described in [List](List.md).

The details can stay fixed (an album: its cover and artist) or follow the focus (seasons and episodes: the
focused row's artwork and synopsis). For the second, call `-frkShowArtSoon:...` from `-frkFocusChanged:`:
it waits 0.15 s and a newer call cancels it, so holding Up/Down stays smooth.

`#import "UI/FRKMediaListScreen.h"` (or `FRKit.h`).

## Example

```objc
FRKMediaListScreen *s = [FRKMediaListScreen listWithTitle:@"Season 1" items:^NSArray *{
    NSMutableArray *rows = [NSMutableArray array];
    for (Episode *e in episodes) {
        FRKListItem *row = [FRKListItem key:e.identifier title:e.name value:e.watched ? @"✓" : @"" action:^{ Play(e); }];
        row.object = e;
        [rows addObject:row];
    }
    return rows;
}];
s.frkBackdropURL = show.backdropURL;
s.frkOnFocus = ^(FRKBaseListScreen *screen, FRKListItem *item) {
    Episode *e = item.object;
    [(FRKMediaListScreen *)screen frkShowArtSoon:e.stillURL size:CGSizeMake(FRKP(430), FRKP(242))
                                           title:e.name meta:e.airDate body:e.overview];
};
[screen frkPush:s];
```

## Features

| Feature | Details |
|---|---|
| Look | `frkSideWidth` (430) is the details column; `frkBackdropDim` (0.86) is the opacity of the background colour over the backdrop. Set both before pushing |
| Details | `-frkShowArt:size:title:meta:body:` now, `-frkShowArtSoon:...` after a short delay. Callable before the screen is built |
| Views | `frkBackdropView`, `frkArtView`, `frkInfoTitle`, `frkInfoMeta`, `frkInfoBody` for further styling |

JellyfinTV's season/episode list (`JFList`) and album track list (`JFTracks`) are subclasses.
