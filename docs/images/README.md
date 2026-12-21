# Documentation images

The screenshots in `docs/components/` are taken on a real Apple TV 3, not mocked up. They are produced by
`tools/capture-docs.sh`, which drives the example appliance (`example/`) over SSH through
the debug channel.

```sh
(cd example && make install IP=<apple tv address>)     # once
tools/capture-docs.sh <apple tv address>                # all images
tools/capture-docs.sh <apple tv address> menu grid      # only these
tools/capture-docs.sh <apple tv address> --video <url>  # stream for the player images
```

Each image is the gallery scene of the same name (see `example/src/Scenes.m`), so a screenshot and the
code that produced it are one search apart. The script needs macOS `sips` to convert the JPEG that the debug
channel produces into a PNG; without it the JPEGs are kept.

Rerun the script after changing a component or its scene, and commit the new images with the change.

| Image | Scene | Shows |
|---|---|---|
| `screen-busy`, `screen-notice`, `screen-keys` | FRKScreen | spinner; notice and toast; key callbacks |
| `images` | FRKImages | plain, sized and rounded, and nil loads |
| `theme-*` | FRKTheme | the themes of [09-themes.md](../09-themes.md); `-list` = as an `FRKListScreen` |
| `rows` | FRKRows | highlighted rows with values |
| `list` | FRKListScreen | sections, note, chevron, icon tile |
| `menu` | FRKMenu | settings menu with footer and initial row |
| `keyboard`, `keyboard-secure` | FRKKeyboard | plain and secure |
| `pin-verify`, `pin-six`, `pin-new` | FRKPinPad | 4 digits, 6 digits, new PIN |
| `tiles` | FRKTile | four styles, lit state, progress, badge, cleared |
| `grid` | FRKGrid | paged grid with progress and badges |
| `shelves`, `shelves-moved` | FRKShelves | initial focus; after moving |
| `textfield`, `textfield-focus` | FRKTextField | caption, placeholder, secure, max length; focus moved |
| `slider`, `slider-adjusted` | FRKSlider | formats, hidden value; adjusted |
| `dialog-alert`, `dialog-confirm`, `dialog-destructive` | FRKDialog | alert; confirm; destructive confirm |
| `dialog-form`, `dialog-form-focus`, `dialog-form-error` | FRKDialog | form; toggle focused; validation error |
| `player-controls`, `player-paused`, `player-nocontrols` | FRKPlayer | overlay; resume point paused; controls hidden (a decoded frame) |
| `appliance` | FRKAppliance | the main menu with the icon |
