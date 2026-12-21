# FRKList and FRKListScreen

The layout of the stock Settings screens (Apple TV Software 7.x). `FRKListScreen` shows an icon tile on the
left and a title over a list on the right. `FRKList` is the list alone, for your own layout: sections, notes,
values, a `>` on rows that open a screen, and the stock focus (dark fill, white outline, soft glow).

`#import "UI/FRKList.h"` (or `FRKit.h`). Gallery scene: `list`. No screenshot has been taken yet.

For the full stock look, call `[[FRKTheme shared] useSettingsLook]` at start-up
(see [theming](../07-theming-and-images.md)).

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
    icon.fillColor = FRKRGB(0x0c0c0c).CGColor;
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
