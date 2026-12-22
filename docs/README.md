# FRKit

Reusable toolkit for Apple TV 3 (Apple TV Software 7.x, iOS 8.4.x, armv7) appliances built on
BackRow. It was factored out of JellyfinTV: everything in the app that is not Jellyfin-specific
lives here, driven by blocks, so a new appliance is mostly a menu of screens.

Class and function prefix: `FRK`. Members of `FRKScreen` subclasses use a `frk` prefix because a
BackRow controller is a UIView with many private members.

## Contents

| Doc | Topic |
|---|---|
| [01-getting-started.md](01-getting-started.md) | Submodule, `appliance.mk` / `framework.mk`, Info.plist, a minimal appliance, CI |
| [02-architecture.md](02-architecture.md) | Runtime start-up, reparenting, boot guard |
| [03-screens-and-callbacks.md](03-screens-and-callbacks.md) | `FRKScreen`, hooks, keys, navigation |
| [04-widgets.md](04-widgets.md) | Component index and the gallery; one page per component in [components/](components/) |
| [05-networking.md](05-networking.md) | HTTP/JSON, WebSocket, reconnecting client, UDP discovery |
| [06-storage.md](06-storage.md) | `FRKSettings`, `FRKJSONStore` |
| [07-theming-and-images.md](07-theming-and-images.md) | `FRKTheme`, metrics, `FRKImages` |
| [08-debugging.md](08-debugging.md) | Logging and the SSH debug channel |
| [09-themes.md](09-themes.md) | The built-in and accent-generated themes, with screenshots; writing your own |

A working appliance is in `example/`: the gallery, with one scene per component feature.
Screenshots for the component pages are in [images/](images/README.md).

## Layout

```
FRKit/
  FRKit.h            umbrella header: #import "FRKit.h"
  appliance.mk       the whole appliance build: include it from a two-line Makefile
  framework.mk       only the toolkit's objects and flags, for an existing Makefile
  Core/              BackRow header, runtime, theme, logging
  UI/                one header + source per component (see 04-widgets.md); FRKUI.h imports all
  Media/             background music queue; the now-playing registry all apps share
  Net/               HTTP, WebSocket, reconnecting client, discovery
  Storage/           settings plist, JSON store
  Debug/             SSH debug channel
  example/           the gallery appliance (one scene per component feature); template for a new app
  tools/             setup-sdk, atv (SSH), install, drive (debug channel), kbd, check-compile, capture-docs
  docs/              these pages; components/ = one page per component; images/
```

## Status

`bash tools/check-compile.sh` passes with 0 errors and 0 warnings (clang against the iOS 9.3 SDK,
same flags as `appliance.mk`), and the example links and signs. The screenshots in [images/](images/README.md)
were taken from the example gallery on an Apple TV 3.
