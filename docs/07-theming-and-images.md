# 07 Theming, metrics and images

## FRKTheme

`[FRKTheme shared]` is the theme in use: colour roles, focus style, font names and `designHeight` (720).
Install one with `[FRKTheme use:...]` after `FRKRuntimeStart`, before screens are built. The built-in themes,
the ones generated from an accent colour, and how to write your own are in [09-themes.md](09-themes.md), with
screenshots. The `FRKColorBG/Card/Accent/Text/Dim` macros read the most used roles.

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
| `FRKStyleFocus(view, focused)` | the theme's row focus on any view |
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
