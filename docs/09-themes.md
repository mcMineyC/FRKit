# 09 Themes

A theme (`FRKTheme`) is a set of colour roles, a focus style and fonts. Install one after
`FRKRuntimeStart`, before screens are built:

```objc
if (!FRKRuntimeStart([FRKConfig configWithAppName:@"MyApp"], nil)) return;
[FRKTheme use:[FRKTheme themeWithAccent:FRKRGB(0x2bb673)]];
```

| Theme | Use it for | Call |
|---|---|---|
| [Jellyfin](#jellyfin) | the default; near-black surfaces, Jellyfin blue | `jellyfinTheme` |
| [Stock Settings](#stock-settings) | an app that should look like part of the Apple TV | `settingsTheme` |
| [Accent, neutral](#accent-neutral) | your colour on blue-black surfaces, like SendspinTV | `themeWithAccent:` |
| [Accent, tinted](#accent-tinted) | your colour everywhere, like WireGuardTV | `tintedThemeWithAccent:` |

The screenshots are the `theme-*` scenes of the gallery on an Apple TV 3. The first image of each theme
shows the components and the colour roles, the second an `FRKListScreen`.

## Jellyfin

The colours of JellyfinTV. This is the default, so an app that never calls `use:` gets it.

```objc
[FRKTheme use:[FRKTheme jellyfinTheme]];
```

![Jellyfin theme](images/theme-jellyfin.png)
![Jellyfin theme, list screen](images/theme-jellyfin-list.png)

## Stock Settings

Black and white, with the outlined focus of the stock Settings app. Pair it with `FRKListScreen`
([List](components/List.md)) for the same layout. Keyboard, dialogs and PIN pad show their focus as a dark
grey fill.

```objc
[FRKTheme use:[FRKTheme settingsTheme]];
```

![Stock Settings theme](images/theme-settings.png)
![Stock Settings theme, list screen](images/theme-settings-list.png)

## Accent, neutral

Give it one colour. Background and cards are always the same blue-black; the accent fills the focused item,
sliders, progress bars and badges.

```objc
[FRKTheme use:[FRKTheme themeWithAccent:FRKRGB(0x2bb673)]];     // SendspinTV's green
```

![Neutral theme, green accent](images/theme-accent-green.png)
![Neutral theme, green accent, list screen](images/theme-accent-green-list.png)

A bright accent gets dark text on the focused item:

```objc
[FRKTheme use:[FRKTheme themeWithAccent:FRKRGB(0xf5a524)]];
```

![Neutral theme, amber accent](images/theme-accent-amber.png)

## Accent, tinted

Also one colour, but background and cards are dark shades of it. A grey accent gives grey surfaces.

```objc
[FRKTheme use:[FRKTheme tintedThemeWithAccent:FRKRGB(0xe83845)]];   // WireGuardTV's red
```

![Tinted theme, red accent](images/theme-tinted-red.png)
![Tinted theme, red accent, list screen](images/theme-tinted-red-list.png)

```objc
[FRKTheme use:[FRKTheme tintedThemeWithAccent:FRKRGB(0x7c5cff)]];
```

![Tinted theme, violet accent](images/theme-tinted-violet.png)

## What the generators adjust

- `accent` is lightened if it would not stand out from the cards (contrast below 1.5:1), e.g. navy.
- `accentText` is the accent lightened until it reads as text on the background (7:1).
- `focusText` is white or dark. The tinted theme takes whichever has more contrast with the accent, and
  white when it is close. The neutral theme keeps white down to 2.5:1, as SendspinTV does on its green.

## Your own theme

Every call returns a new object, so start from the closest one and change what you need:

```objc
FRKTheme *t = [FRKTheme themeWithAccent:FRKRGB(0xff7a00)];
t.background = [UIColor blackColor];
t.focusStyle = FRKFocusOutline;
[FRKTheme use:t];
```

To reuse it, or to add one to FRKit, put it in a category:

```objc
@implementation FRKTheme (MyApp)
+ (instancetype)myAppTheme {
    FRKTheme *t = [self tintedThemeWithAccent:FRKRGB(0x8e44ad)];
    t.card = FRKRGB(0x2a1433);
    return t;
}
@end
```

| Role | Used for |
|---|---|
| `background` | screens |
| `card`, `cardFocused` | buttons, keys, fields; focused fields and sliders |
| `accent` | fill of the focused item, badge |
| `bar` | fill of sliders, progress bars and toggles; follows `accent` unless set |
| `accentText` | the accent as text or glyph; for your own labels |
| `text`, `dim` | titles; captions, hints, notes |
| `rowText`, `secondary` | title and value of an unfocused row |
| `focusText`, `focusSecondary` | title and value on the focused item |
| `border` | outline of dialog cards |
| `danger`, `dangerText` | focused destructive button; destructive and error text |
| `iconTile`, `iconGlyph` | icon tile of `FRKListScreen`; the colour to draw your icon in |
| `focusStyle` | `FRKFocusFill` or `FRKFocusOutline`, for rows and `FRKStyleFocus` |
| `regularFontName`, `mediumFontName`, `lightFontName` | fonts |

Views read most colours when they are built. After `use:`, screens that already exist keep a mix of old and new
colours, so choose the theme at start-up.

To add a theme to this page: add a `theme-*` scene to `example/src/Scenes.m` and `tools/capture-docs.sh`,
then run `tools/capture-docs.sh <ip> theme-<name>`.
