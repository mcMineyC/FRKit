# FRKList and FRKListScreen

The layout of the stock Settings screens (Apple TV Software 7.x). `FRKListScreen` shows an icon tile on the
left and a title over a list on the right. `FRKList` is the list alone, for your own layout: sections, notes,
values, a `>` on rows that open a screen, and the theme's focus: an accent fill, or the stock dark fill
with a white outline.

`#import "UI/FRKList.h"` (or `FRKit.h`). Gallery scene: `list`.

## One list, several looks

All the list screens share one base class, `FRKBaseListScreen`: a title, an `FRKList` and an optional footer,
filled from `FRKListItem` objects. It handles the keys (Up/Down move, Select runs the row's action and
reloads, Play/Pause goes to `-frkPlayPause:`), the reloads and keeping focus on the same row key. The
subclasses only change the look:

| Class | Look |
|---|---|
| `FRKBaseListScreen` | a centered column |
| `FRKMenu` | centered compact rows (`FRKRows`): options and pickers. See [Menu](Menu.md) |
| `FRKListScreen` | the stock Settings layout: icon tile on the left, title over the list on the right |
| `FRKMediaListScreen` | backdrop, artwork and details on the left, compact rows on the right. See [MediaList](MediaList.md) |

`FRKRows` is `FRKList` with compact metrics. For your own look, subclass `FRKBaseListScreen` and override the
layout hooks (`-frkTitleFrame`, `-frkListFrame`, `-frkMakeList:`, `-frkBuildBackground`, `-frkBuildSide`...).
The behaviour hooks are `-frkItems`, `-frkFocusChanged:`, `-frkSelect:` and `-frkPlayPause:`; each defaults
to the matching block (`frkItemsBlock`, `frkOnFocus`, the row's `action`, `frkOnPlayPause`).

## Screenshot

![list](../images/list.png)

In the other themes: [themes](../09-themes.md).

For the full stock look, call `[FRKTheme use:[FRKTheme settingsTheme]]` at start-up
(see [themes](../09-themes.md)).

## Example

```objc
static BOOL gOn = YES;

FRKListScreen *s = [FRKListScreen listWithTitle:@"Network" items:nil];
__weak FRKListScreen *weak = s;
s.frkItemsBlock = ^NSArray *{               // runs on every appear, after each selection and on frkReload
    return @[
        [FRKListItem key:@"wifi" title:@"Wi-Fi" value:gOn ? @"On" : @"Off" action:^{ gOn = !gOn; }],
        [[FRKListItem key:@"about" title:@"About" value:nil action:^{ [weak frkPush:MakeAbout()]; }] withChevron],
        [FRKListItem header:@"Networks" value:@"Searching…"],
        [FRKListItem note:@"No networks found"],
    ];
};
s.frkOnBuildTile = ^(UIView *tile) {        // draw the icon
    CAShapeLayer *icon = FRKGlyphLayer(CGRectInset(tile.bounds, FRKP(66), FRKP(66)), MyGlyphPath());
    icon.fillColor = [FRKTheme shared].iconGlyph.CGColor;
    [tile.layer addSublayer:icon];
};
```

Or subclass `FRKListScreen` and override `-frkItems` and `-frkBuildTile:`.

## Features

| Feature | API |
|---|---|
| Row | `FRKListItem key:title:value:action:`; a nil action does nothing on Select |
| Opens a screen | `withChevron` adds the `>` |
| Section caption | `header:value:`; never focused |
| Dimmed text row | `note:`; never focused |
| Live updates | `frkReload` rebuilds the rows; focus stays on the same `key`, else moves to the nearest row |
| Focus | `frkFocusedItem`, `frkMove:`, `frkFocusKey:` on `FRKList` (`screen.frkList`, nil until the screen is built) |
| Title | `frkTitle`; may change while shown |
| Icon tile | `frkOnBuildTile`, or override `frkBuildTile:` |

## Notes

- Give every row a unique, stable `key`: it is how focus survives an update.
- Rows are 53 design points tall. The metrics were measured from a screenshot of the stock General screen.
- `FRKList` does not handle keys; `FRKListScreen` does. Up, Down and Select never reach `frkOnKey`.
