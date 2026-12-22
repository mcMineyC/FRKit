# 01 Getting started

## Add FRKit to your app

Use a git submodule, so each app pins the FRKit version it was tested with:

```sh
git submodule add https://github.com/mcMineyC/FRKit.git FRKit
git commit -m "Add FRKit"
```

People who clone your app need the submodule too:

```sh
git clone --recursive <your app>                 # or, in an existing clone:
git submodule update --init FRKit
```

To move to a newer FRKit, update the submodule and commit the new pointer:

```sh
git -C FRKit pull origin main      # or check out a tag
git add FRKit && git commit -m "Update FRKit"
```

Any other location works too (a sibling checkout, a vendored copy): the Makefiles find FRKit from
the path you include them by.

## Build: appliance.mk (recommended)

`appliance.mk` is the whole build. A Makefile can be two lines:

```make
NAME := MyApp
include FRKit/appliance.mk
```

It builds every `src/*.m` together with the toolkit into `build/MyApp.frappliance`, copies
`Info.plist` and the contents of `Resources/` into it, and signs it with `ldid`.

| Target | Does |
|---|---|
| `make` | build the bundle |
| `make sdk` | fetch and patch the iOS 9.3 SDK into `FRKit/vendor/sdk` (`make` also does this when the SDK is missing) |
| `make install IP=<ip>` | copy it to the Apple TV, install `Resources/AppIcon.png` as the main-menu icon, restart the UI |
| `make deb VERSION=1.2.0` | pack the app as `out/<NAME>_1.2.0.deb`, for `dpkg -i` or an apt repository |
| `make log IP=<ip>` | follow `/var/mobile/Library/Logs/<NAME>.log` |
| `make uninstall IP=<ip>` | remove it and restart the UI |
| `make clean` | delete `build/` |

Optional variables, set before the include:

| Variable | Default | Meaning |
|---|---|---|
| `KEY` | `com.apple.frontrow.appliance.<name>` | bundle identifier and main-menu key; must match `CFBundleIdentifier` |
| `SRC_DIR` | `src` | your sources; also on the include path |
| `SRCS` | `$(SRC_DIR)/*.m` | the source list |
| `INFO_PLIST` | `Info.plist` | |
| `RESOURCES` | `Resources` | copied into the bundle |
| `SDK` | `FRKit/vendor/sdk/iPhoneOS9.3.sdk` | fetched there on the first build if missing; point it at an SDK you already have, or symlink one there |
| `APP_CFLAGS`, `APP_LDFLAGS` | empty | extra compiler and linker flags |

Use the same string for `NAME` and `FRKConfig`'s `appName`: `make log` and the boot-guard reset in
`make install` derive their file names from it.

Your own targets go after the include; `all` stays the default. `example/Makefile` adds an icon
rule this way.

The SSH login is `root` with password `alpine` (Blackb0x default). Set `ATV_PASSWORD` to change it.

## Build: framework.mk (keep your own Makefile)

If you already have a Makefile, include only the toolkit's rules, after defining `SDK` and `CFLAGS`:

```make
include FRKit/framework.mk
CFLAGS   += $(FRK_CFLAGS)      # -IFRKit
OBJS     += $(FRK_OBJS)        # every FRKit/{Core,Debug,Net,Storage,UI}/*.m, built into build/obj/frk/
LDFLAGS  += $(FRK_LDFLAGS)     # Foundation, UIKit, QuartzCore, CoreGraphics, AVFoundation, CoreMedia, CoreVideo
```

Make your own objects depend on `$(FRK_HDRS)` so header edits rebuild them:

```make
build/obj/%.o: src/%.m $(FRK_HDRS) | $(SDK)
	clang $(CFLAGS) -c $< -o $@
```

`framework.mk` only adds a pattern rule for the toolkit objects; it does not touch your default
target. It also defines `FRK_SDK` and `FRK_TARGET` (`armv7-apple-ios8.0`) if you want them.
The tools work from any app: `sh FRKit/tools/install.sh <ip> build/MyApp.frappliance`.

The toolkit is compiled into your bundle (appliances are single `-bundle` binaries). It is
built with ARC, like the app. Link without `-fobjc-arc`: the driver would otherwise ask for
libarclite, which iOS 8 doesn't need.

## Info.plist

Point `NSPrincipalClass` at your `FRKAppliance` subclass. The remaining keys are the usual
BackRow appliance keys (`FRApplianceName`, `FRApplianceDataSourceType`, `FRRemoteAppliance`, ...);
copy `example/Info.plist` and change the names, `CFBundleExecutable` (= `NAME`) and
`CFBundleIdentifier` (= `KEY`).

## Minimal appliance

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
    c.makeRootScreen = ^FRKScreen *{ return [FRKMenu menuWithTitle:@"Hello" items:^NSArray *{
        return @[[FRKMenuItem title:@"Say hi" value:nil action:^{ FRKToastNext(@"Hi"); }]];
    }]; };
    return c;
}
@end

__attribute__((constructor))
static void MyAppInit(void) {
    @autoreleasepool {
        FRKRuntimeStart([FRKConfig configWithAppName:@"MyApp"], nil);
    }
}
```

`FRKRuntimeStart` must run from a constructor in the bundle so the toolkit classes are
reparented onto BackRow before AppleTV.app uses them. See [02-architecture.md](02-architecture.md).

The complete version is `example/`.

## Checking your code without a device

```sh
FRK_CHECK_FLAGS=-Isrc bash FRKit/tools/check-compile.sh src/*.m
```

runs clang with the build flags and `-fsyntax-only`: no linker, no `ldid`, no Apple TV.

## CI (GitHub Actions)

Check out the submodule, cache the SDK, then build:

```yaml
- uses: actions/checkout@v4
  with:
    submodules: true
- uses: actions/cache@v4
  with:
    path: FRKit/vendor/sdk
    key: sdk-${{ hashFiles('FRKit/tools/setup-sdk.sh') }}
- run: brew install ldid
- run: make
```

`make` fetches the SDK only on a cache miss.

### Releases

FRKit has a reusable workflow that builds a `.deb` for each version tag and attaches it to a GitHub release. Add
`.github/workflows/release.yml` to the app:

```yaml
name: Release .deb
on:
  push:
    tags: ['v[0-9]*']
  workflow_dispatch:
permissions:
  contents: write
jobs:
  deb:
    uses: mcMineyC/FRKit/.github/workflows/release-appliance.yml@main
```

Then `git tag v1.2.0 && git push origin v1.2.0`. A suffix (`v1.2.0-beta1`) makes it a prerelease. Set `DEB_DESCRIPTION`
in the Makefile; `DEB_PACKAGE` defaults to `com.<name>`. The workflow's inputs `apps`, `frkit` and `setup` are for
repositories with several apps, another submodule path, or steps before the build.
