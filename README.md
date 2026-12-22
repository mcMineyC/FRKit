# FRKit

A source-level toolkit for building Apple TV 3 appliances (Apple TV Software 7.x, iOS 8.4.x, armv7, jailbroken) on top of BackRow. It was factored out of [JellyfinTV](https://github.com/mcMineyC/JellyfinTV): everything in that app that is not Jellyfin-specific lives here, configured with blocks instead of subclassing.

## What's in it

| Folder / file | Provides |
|---|---|
| `Core/` | Runtime start-up and boot-loop guard, logging, [themes](docs/09-themes.md) (built-in, or generated from one accent colour) and 720p-scaled metrics, BackRow declarations |
| `UI/` | One header and source per component: `FRKScreen`, `FRKImages`, `FRKRows`, `FRKMenu`, `FRKList`, `FRKKeyboard`, `FRKPinPad`, `FRKTile`, `FRKGrid`, `FRKShelves`, `FRKTextField`, `FRKSlider`, `FRKDialog`, `FRKPlayer`, `FRKAppliance`; `FRKUI.h` imports them all |
| `Media/` | `FRKAudioQueue` (background music) and `FRKMediaCenter`: the [system-wide now playing](docs/components/MediaCenter.md), shared by every FRKit app on the box |
| `Net/` | JSON HTTP client, WebSocket (RFC 6455), reconnecting WebSocket client, UDP broadcast discovery |
| `Storage/` | `FRKSettings` (plist with defaults) and `FRKJSONStore` (atomic JSON file) |
| `Debug/` | SSH-driven debug channel: screenshots, key presses, custom commands |
| `appliance.mk` | The whole appliance build: compile, link, sign, `install`, `log`, `uninstall` |
| `framework.mk` | Only the toolkit's objects and flags, for a Makefile you want to keep |
| `example/` | The gallery appliance: every component, one scene per feature. Also the template for a new app |
| `tools/` | SDK setup, SSH helper, install, debug-channel driver, compile check, doc screenshots |
| `docs/` | Full documentation; one page per component in `docs/components/` |

Class and function prefix is `FRK`. Members of screen subclasses use `frk`, because a BackRow controller is a UIView with many private members.

## Quick start

1. Add FRKit to your app as a git submodule:

   ```sh
   git submodule add https://github.com/mcMineyC/FRKit.git FRKit
   ```

2. Write a Makefile:

   ```make
   NAME := MyApp
   include FRKit/appliance.mk
   ```

   Then `make` and `make install IP=<apple tv>`. The first build fetches the iOS 9.3 SDK into `FRKit/vendor/sdk`.

3. Subclass `FRKAppliance`, name it as `NSPrincipalClass` in `Info.plist` (copy `example/Info.plist` and change the names), and start the runtime from a constructor:

   ```objc
   #import "FRKit.h"

   @interface MyAppliance : FRKAppliance
   @end

   @implementation MyAppliance
   + (FRKApplianceConfig *)frkConfig {
       FRKApplianceConfig *c = [[FRKApplianceConfig alloc] init];
       c.name = @"My App";
       c.identifier = @"myapp";
       c.fallbackKey = @"com.apple.frontrow.appliance.myapp";
       c.makeRootScreen = ^FRKScreen *{
           return [FRKMenu menuWithTitle:@"Hello" items:^NSArray *{
               return @[[FRKMenuItem title:@"Say hi" value:nil action:^{ FRKToastNext(@"Hi"); }]];
           }];
       };
       return c;
   }
   @end

   __attribute__((constructor))
   static void MyAppInit(void) {
       @autoreleasepool { FRKRuntimeStart([FRKConfig configWithAppName:@"MyApp"], nil); }
   }
   ```

The full walkthrough, including an existing Makefile and CI, is [docs/01-getting-started.md](docs/01-getting-started.md). A runnable gallery of every component is in `example/`.

## Install the apps with apt

On the Apple TV, as root, add the repository:

```sh
echo 'deb https://raw.githubusercontent.com/mcMineyC/FRKit/apt/ /' > /etc/apt/sources.list.d/frkit.list && apt-get update
```

Then `apt-get install com.jellyfintv` (or `com.bluetoothtv`, `com.sendspintv`, `com.slintjellyfin`, `com.slintgallery`, `com.mcMineyC.wireguard-tv`, `com.mcMineyc.remote-tv`); `apt-get update && apt-get upgrade` updates them. The packages are not signed, so apt asks before it installs them. HTTPS needs current root certificates on the box: [Blackb0x--](https://github.com/regulad/Blackb0x--) installs them.

An app appears here after its first GitHub release with a `.deb`; the list is [apps.txt](https://github.com/mcMineyC/FRKit/blob/apt/apps.txt) on the `apt` branch.

## Requirements

- Xcode Command Line Tools and `ldid` (`brew install ldid`)
- The iOS 9.3 SDK: `make sdk` (or `tools/setup-sdk.sh [dest]`) fetches it from theos/sdks and patches it for the current linker
- A jailbroken Apple TV 3 to run it on

The toolkit is compiled into your appliance bundle; there is no separate library to install.

## Working on FRKit itself

```sh
tools/setup-sdk.sh                 # once: vendor/sdk/iPhoneOS9.3.sdk
bash tools/check-compile.sh        # syntax/type check of the toolkit and the example
cd example && make                 # build the gallery; make install IP=... to try it
```

## Documentation

Start with [docs/README.md](docs/README.md). Working on the box, with tools and next to other sessions (for agents): [HANDOFF.md](HANDOFF.md). Topics: getting started, architecture, screens and callbacks, the components (one page each, with an example and screenshots), networking, storage, theming and images, and debugging.

## Status

`bash tools/check-compile.sh` passes with 0 errors and 0 warnings (clang against the iOS 9.3 SDK), and the example links and signs. The screenshots in `docs/images/` come from the example gallery running on an Apple TV 3.
