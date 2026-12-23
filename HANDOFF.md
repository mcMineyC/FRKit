# FRKit handoff: notes for agents

Practical knowledge for building and testing FRKit apps on a real Apple TV 3, gathered while building
the apps that use FRKit (JellyfinTV, BluetoothTV). The API itself is in [docs/](docs/README.md); this page
covers the box, the tools and working next to other sessions. App-specific notes stay in each app's
own handoff.

## The box

- **Target:** Apple TV 3 (AppleTV3,2, board J33iAP, iOS 8.4.x, armv7), jailbroken (Blackb0x). SSH login
  `root` / `alpine` (`ATV_PASSWORD` overrides it).
- **Run commands** with `sh FRKit/tools/atv.sh <ip> '<cmd>'`. It enables the legacy SSH algorithms the
  old OpenSSH needs, and its stdout is clean, so `atv.sh <ip> 'cat file' > local` copies binary files.
- In **zsh**, `A='sh tools/atv.sh <ip>'; $A cmd` does not word-split. Use a function instead:
  `A() { sh FRKit/tools/atv.sh 192.168.1.67 "$1"; }`.
- **SSH after a restart:** after `killall AppleTV` (every `make install`) or a reboot, ssh can fail with
  "Connection timed out during banner exchange". Wait ~60 s after a UI restart and ~170 s after `reboot`,
  then retry every 30 s. The load average is ~40 right after a boot.
- **A UI restart takes about a minute.** `tools/drive.sh` commands sent before the app has loaded end with
  "TIMEOUT waiting for app".
- **Not on the box:** `lsof`, `strings`, `ioreg`, any compiler. Present: `otool`, `ldid`, `plutil`,
  `python2.5`, `xxd`, `tar`, `launchctl`, `killall`, `sysctl`, `nvram`. To probe IOKit, cross-compile a
  small tool (below).
- The IR remote and SSH keep working whatever an app or daemon does, so you cannot lock yourself out
  short of breaking AppleTV.app's start. The boot guard covers that (docs/02-architecture.md).

## Building things that are not appliances

The same toolchain builds command-line tools and daemons for the box:

```sh
clang -target armv7-apple-ios8.0 -isysroot FRKit/vendor/sdk/iPhoneOS9.3.sdk -Wl,-undefined,dynamic_lookup tool.c -o tool
ldid -S tool        # fake signature; the box refuses unsigned binaries
```

- `-Wl,-undefined,dynamic_lookup` is needed: the patched SDK stubs do not export some libSystem symbols
  (`memcpy`, `strchr`, ...). The flag also hides genuinely missing symbols until the binary crashes on
  the box. So check the link: compare `nm -u` against the SDK's `.tbd` stubs, and allow-list `mem*`/`str*`.
- The SDK has **no IOKit headers**. Declare the few functions you use by hand
  (`IOServiceMatching`, `IOServiceGetMatchingService`, `IORegistryEntrySearchCFProperty`, ...) and link
  `-framework IOKit`.
- Assembly files (`.s`, e.g. `.incbin`) need `-isysroot` too, or clang warns about the macOS sysroot.
- Push tools to a directory of your own (e.g. `/var/mobile/<app>/`), not to system paths.

## Hooking stock AppleTV.app (MobileSubstrate)

- AppleTV.app's bundle id is **`com.apple.lowtide`**: use it as the Substrate filter.
- Look up `MSHookMessageEx` with `dlsym` from CydiaSubstrate, so the dylib links without Substrate headers.
- Hook the smallest method that does the job, and call the original when your appliance is not loaded.
  For example, BluetoothTV replaces only `-[SettingsGeneralViewController _bluetoothSettingSelected]`.
- Install to `/Library/MobileSubstrate/DynamicLibraries/<Name>.{dylib,plist}`, then `killall AppleTV`.
- To find methods: `otool -ov` / a class dump of `/Applications/AppleTV.app/AppleTV`, plus
  `otool -tvV` around the selector.
- To wake the screen saver from code (e.g. for a prompt): `[[ATVScreenSaverManager singleton] _updateActivity:nil]`.

## launchd on iOS 8 (for daemons next to an app)

- **`launchctl unload -w` does not persist** when the job is already unloaded: it prints "Could not find
  specified service" and stores nothing. Use **`launchctl disable system/<label>`** /
  `launchctl enable system/<label>`. They are stored in `/private/var/db/com.apple.xpc.launchd/disabled.plist`;
  `launchctl print-disabled system` shows them.
- A disabled job will not `load` until it is enabled again.
- Use `KeepAlive` with a `ThrottleInterval` (e.g. 10 s), so a crashing daemon does not spin.
- Daemons started by launchd at boot can use AudioSession/AudioQueue, but retry the session setup if
  it fails early.

## Testing UI on the device

- `tools/drive.sh <ip> <AppName> <out.jpg|-> <commands>` presses keys and takes screenshots
  (docs/08-debugging.md). Remote actions: 1 Menu, 3 Up, 4 Down, 5 Select, 6 Left, 7 Right, 10 Play/Pause,
  11 Play/Pause held (an event of its own: use `key 11`, not `hold 10`).
- The debug flag only takes effect at app load: after creating it, `killall AppleTV` once.
- Add app-specific debug commands (`open`, demo data for a prompt, ...), so every screen is reachable
  without a real remote or a real backend.
- Screenshots do not include the hardware video layer: use `vframe` for video.
- Keep screenshots of each finished screen in the app repo; they are the cheapest regression check.

## Git and working next to other sessions

- **Apps pin FRKit as a submodule.** An app builds against its own `FRKit/` checkout, not against
  `~/Developer/FRKit`. Change FRKit in FRKit (on a branch, with a PR to `main`), then bump each app's pin
  and rebuild that app.
- **Use a git worktree per session** for FRKit work (`git worktree add -b <branch> ../FRKit-<topic> origin/main`).
  Do not edit, switch branches or commit in a checkout that another session is using.
- **Several Claude sessions may share the Mac and the Apple TV.** Before installing, restarting the UI
  or rebooting the box, tell the other sessions (ListAgents / SendMessage), and do not touch the box while
  another session holds it. One `make install` restarts AppleTV.app for everyone.
- **Never commit Apple's or Broadcom's files** (binaries pulled from the box, firmware, disassembly, SDK).
  The SDK is fetched into `vendor/sdk` and is ignored. Apps keep such files in a private repo.
- Commit after each finished step, with a message that says what changed and why.
