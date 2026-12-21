# FRKCodeScreen

"Enter this code on another device" sign-in: Quick Connect, device pairing, TV-code logins. On appear it asks
`frkOnStart` for a code and shows it large, with instructions under it. Then it calls `frkOnPoll` every
`frkPollInterval` seconds (3) until the poll says it is done. Polls never overlap, and they stop when the
screen goes away.

`#import "UI/FRKCodeScreen.h"` (or `FRKit.h`).

## Example

```objc
FRKCodeScreen *c = [[FRKCodeScreen alloc] init];
c.frkTitle = @"Pair this Apple TV";
c.frkMessage = @"Open example.com/pair on your phone and enter this code.";
c.frkOnStart = ^(FRKCodeScreen *screen, void (^show)(NSString *code, NSString *error)) {
    [MyServer newPairingCode:^(NSString *code, NSError *error) { show(code, error.localizedDescription); }];
};
c.frkOnPoll = ^(FRKCodeScreen *screen, void (^done)(BOOL finished)) {
    [MyServer checkPairing:screen.frkCode done:^(BOOL paired) {
        done(paired);
        if (paired) SignedIn(screen);
    }];
};
[screen frkPush:c];
```

`-frkRestart` asks for a new code. JellyfinTV's Quick Connect uses this screen.
