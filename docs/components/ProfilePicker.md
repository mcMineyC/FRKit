# FRKProfilePicker

A "Who's watching?" screen: a row of profile tiles and an Add tile. Each tile shows a picture, or a drawn
avatar (a shaded square in one of 12 colours with the name's initial), the name, a detail line (e.g. the
server), and a lock badge for PIN-protected profiles. Left/Right move, Select chooses (or adds), Play/Pause
manages the focused profile, Menu goes back. The row slides when it is wider than the screen.

`#import "UI/FRKProfilePicker.h"` (or `FRKit.h`).

## Example

```objc
FRKProfilePicker *p = [[FRKProfilePicker alloc] init];
p.frkLogoText = @"MyApp";
p.frkProfilesBlock = ^NSArray *{
    NSMutableArray *out = [NSMutableArray array];
    for (Account *a in accounts) {
        FRKProfile *pr = [FRKProfile profileWithKey:a.identifier name:a.name detail:a.serverName];
        pr.imageURL = a.pictureURL;       // nil: the drawn avatar only
        pr.colorIndex = a.colour;         // 0..FRKAvatarColorCount-1
        pr.locked = a.hasPin;
        pr.object = a;
        [out addObject:pr];
    }
    return out;
};
p.frkOnChoose = ^(FRKProfilePicker *picker, FRKProfile *profile) { Open(profile.object); };
p.frkOnAdd = ^(FRKProfilePicker *picker) { [picker frkPush:SignIn()]; };
p.frkOnManage = ^(FRKProfilePicker *picker, FRKProfile *profile) { [picker frkPush:Manage(profile.object)]; };
```

## Features

| Feature | Details |
|---|---|
| Texts | `frkHeading`, `frkEmptyHeading`, `frkHint`, `frkEmptyHint`, `frkAddTitle`, `frkAddDetail`, `frkLogoText` |
| Focus | `frkFocusKey` (a profile key, or "+" for the Add tile) is kept across reloads; `frkFocusedProfile` |
| Profiles | `FRKProfile.alert` dims the picture and shows the detail in the accent colour (e.g. signed out) |
| Reload | the tiles are rebuilt on every appear and on `-frkReload` |
| Subclassing | override `-frkProfiles`, `-frkChoose:`, `-frkAdd`, `-frkManage:` instead of the blocks |
| Helpers | `FRKAvatarImage(name, colour, size, radius)` and `FRKLockBadge(size)` for your own layouts; `FRKProfileTile` for a single tile |

JellyfinTV's profile switcher (`JFProfiles`) is a subclass.
