# 04 Components

Every UI component has its own header, source file and doc page, each with an example and screenshots taken on
an Apple TV (see [images/README.md](images/README.md)). `#import "FRKit.h"` for all of them, or one
header, e.g. `#import "UI/FRKGrid.h"`.

| Component | Header | What it is | Doc |
|---|---|---|---|
| `FRKScreen` | `UI/FRKScreen.h` | base screen: keys, hooks, spinner, notice, toast | [Screen](components/Screen.md) |
| `FRKImages` | `UI/FRKImages.h` | async image loader, memory and disk cache | [Images](components/Images.md) |
| `FRKList`, `FRKBaseListScreen`, `FRKListScreen` | `UI/FRKList.h`, `UI/FRKBaseListScreen.h`, `UI/FRKListScreen.h` | list widget, the list-screen base class, and the stock Settings layout | [List](components/List.md) |
| `FRKRows` | `UI/FRKRows.h` | `FRKList` with compact rows | [Rows](components/Rows.md) |
| `FRKMenu` | `UI/FRKMenu.h` | list screen: centered compact rows | [Menu](components/Menu.md) |
| `FRKMediaListScreen` | `UI/FRKMediaListScreen.h` | list screen: backdrop, artwork and details beside compact rows | [MediaList](components/MediaList.md) |
| `FRKKeyboard` | `UI/FRKKeyboard.h` | on-screen keyboard (also Bluetooth and Remote app) | [Keyboard](components/Keyboard.md) |
| `FRKPinPad` | `UI/FRKPinPad.h` | PIN verify / new PIN | [PinPad](components/PinPad.md) |
| `FRKTile` | `UI/FRKTile.h` | artwork tile: title, subtitle, progress, badge | [Tile](components/Tile.md) |
| `FRKGrid` | `UI/FRKGrid.h` | paged poster grid | [Grid](components/Grid.md) |
| `FRKShelves` | `UI/FRKShelf.h` | stacked horizontal shelves of tiles | [Shelves](components/Shelves.md) |
| `FRKTextField` | `UI/FRKTextField.h` | single-line text field | [TextField](components/TextField.md) |
| `FRKSlider` | `UI/FRKSlider.h` | value slider | [Slider](components/Slider.md) |
| `FRKDialog` | `UI/FRKDialog.h` | alert, confirm and form dialog | [Dialog](components/Dialog.md) |
| `FRKPlayer` | `UI/FRKPlayer.h` | video player, controls can be hidden, subclass hooks for servers | [Player](components/Player.md) |
| `FRKAudioQueue` | `Media/FRKAudioQueue.h` | background music queue: shuffle, repeat, skip, reports | [AudioQueue](components/AudioQueue.md) |
| `FRKMediaCenter` | `Media/FRKMediaCenter.h` | what every app on the box is playing: publish, list, control | [MediaCenter](components/MediaCenter.md) |
| `FRKNowPlaying`, `FRKNowPlayingView`, `FRKNowPlayingSources`, `FRKNowBar` | `UI/FRKNowPlaying.h`, `UI/FRKNowPlayingView.h`, `UI/FRKNowPlayingSources.h`, `UI/FRKNowBar.h` | Now Playing screen for any source, the list of all sources, and the now-playing strip | [NowPlaying](components/NowPlaying.md) |
| `FRKProfilePicker` | `UI/FRKProfilePicker.h` | "Who's watching?" profile tiles, drawn avatars | [ProfilePicker](components/ProfilePicker.md) |
| `FRKDetailScreen` | `UI/FRKDetailScreen.h` | item page: artwork, text, button row | [Detail](components/Detail.md) |
| `FRKCodeScreen` | `UI/FRKCodeScreen.h` | pairing-code sign-in that polls | [CodeScreen](components/CodeScreen.md) |
| `FRKAppliance` | `UI/FRKAppliance.h` | main-menu entry | [Appliance](components/Appliance.md) |

`UI/FRKUI.h` is the umbrella that imports all of them.

## The gallery

`example/` is an appliance that shows every component. Its menu lists the components; under each is
one scene per feature (`example/src/Scenes.m`). The same scenes produce the screenshots. Run one
directly from the Mac with the debug channel: `scene <id>` (see [08-debugging.md](08-debugging.md)).

## Which one do I use?

- A list of options or settings: `FRKMenu`. A list inside your own layout: `FRKRows` or `FRKList`.
- Children of a media item (seasons, episodes, album tracks) with artwork: `FRKMediaListScreen`.
- A list screen with your own look: subclass `FRKBaseListScreen` and override its layout hooks.
- Music that keeps playing while the user browses: `FRKAudioQueue`, shown by `FRKNowPlaying` and `FRKNowBar`.
- Your own playback engine in the system-wide Now Playing: publish an `FRKMediaSource`.
- Settings that look like the stock Settings app, with sections or rows that change while shown: `FRKListScreen`.
- A wall of artwork, thousands of items: `FRKGrid`. A few labelled rows of artwork: `FRKShelves`.
- Asking for text: `FRKKeyboard`. Text as part of a form: `FRKTextField`, or a field inside `FRKDialog`.
- A yes/no question, a message, or a small settings form: `FRKDialog`.
- A number in a range: `FRKSlider`.
- Playing video: `FRKPlayer`.
