# 07 Theming, metrics and images

## FRKTheme

`[FRKTheme shared]` holds the colours (`background`, `card`, `accent`, `text`, `dim`), the font names
(`regularFontName`, `mediumFontName`, `lightFontName`) and `designHeight` (720). Set them once,
after `FRKRuntimeStart`, before screens are built. The `FRKColorBG/Card/Accent/Text/Dim` macros
read from it.

### The stock Settings look

`[[FRKTheme shared] useSettingsLook]` sets the colours of the stock Settings screens: black background,
white text, dark grey accent. For the matching layout and focus use `FRKListScreen`
([List](components/List.md)); for your own views, `FRKStyleFocus(view, YES)` draws the stock focus (dark
fill, white outline, soft glow). The other components take the colours but keep their own focus style: a
filled highlight in the accent colour.

```objc
if (!FRKRuntimeStart([FRKConfig configWithAppName:@"MyApp"], nil)) return;
[[FRKTheme shared] useSettingsLook];
```

Fonts are referenced by name on purpose: the system UI font has no usable glyphs inside AppleTV.app
on 8.4.x.

## Metrics

Layout is authored for a 1280x720 canvas and scaled to the real interface:

| Function | Use |
|---|---|
| `FRKP(v)` | scale a 720p design value |
| `FRKScreenSize()` | real interface size |
| `FRKFont(size)`, `FRKBoldFont`, `FRKLightFont` | fonts, size in 720p points |
| `FRKRGB(0xRRGGBB)` | colour from hex |
| `FRKLabel(font, color, lines)` | configured UILabel |
| `FRKStyleFocus(view, focused)` | stock Settings focus on any view |
| `FRKGlyphLayer(frame, path)` | shape layer for a symbol drawn in a 100x100 box |

## FRKImages

```objc
[FRKImages load:url into:imageView];                                  // stale loads are ignored
[FRKImages load:url into:imageView size:px radius:8];                 // pre-rendered
```

The second form decodes straight to a `px`-sized aspect-fill bitmap with rounded corners baked in,
so the view needs no clipping or scaling and scrolling causes no offscreen passes. This is what
the tile and grid use. The disk cache folder (inside Caches) is `FRKImages.diskCacheName`, set from
`FRKConfig.imageCacheName` by `FRKRuntimeStart`.
