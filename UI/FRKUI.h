// FRKit UI umbrella: imports one header per component. Import "FRKit.h" (or this) to get them all,
// or import a single component header, e.g. "UI/FRKGrid.h". See docs/components/.
//
//   FRKScreen           base screen, key handling, overlays     FRKShelves        stacked shelves of tiles
//   FRKImages           async image loader and cache             FRKTextField      single-line text field
//   FRKList             list widget: sections, values, focus     FRKSlider         value slider
//   FRKRows             FRKList with compact rows                FRKDialog         alert / confirm / form
//   FRKBaseListScreen   title + list + footer screen             FRKPlayer         video player (subclassable)
//   FRKMenu             ... centered, compact rows               FRKNowPlaying     Now Playing screen
//   FRKListScreen       ... stock Settings layout                FRKNowBar         now-playing strip
//   FRKMediaListScreen  ... backdrop, artwork, rows              FRKNowPlayingSources  every app's sources
//   FRKKeyboard         on-screen keyboard                       FRKProfilePicker  "Who's watching?" profiles
//   FRKPinPad           PIN entry                                FRKDetailScreen   item page with buttons
//   FRKTile             artwork tile                             FRKCodeScreen     pairing-code sign-in
//   FRKGrid             paged poster grid                        FRKAppliance      main-menu entry
//   FRKNowPlayingView   Now Playing, to embed in a screen
//
// Media/ (imported by FRKit.h) has the background music queue, FRKAudioQueue, and FRKMediaCenter: what every app
// on the box is playing, which FRKNowPlaying, FRKNowPlayingSources and FRKNowBar show.

#import "Core/FRKCore.h"
#import "UI/FRKScreen.h"
#import "UI/FRKImages.h"
#import "UI/FRKList.h"
#import "UI/FRKRows.h"
#import "UI/FRKBaseListScreen.h"
#import "UI/FRKMenu.h"
#import "UI/FRKListScreen.h"
#import "UI/FRKMediaListScreen.h"
#import "UI/FRKKeyboard.h"
#import "UI/FRKPinPad.h"
#import "UI/FRKTile.h"
#import "UI/FRKGrid.h"
#import "UI/FRKShelf.h"
#import "UI/FRKTextField.h"
#import "UI/FRKSlider.h"
#import "UI/FRKDialog.h"
#import "UI/FRKPlayer.h"
#import "UI/FRKNowPlayingView.h"
#import "UI/FRKNowPlaying.h"
#import "UI/FRKNowBar.h"
#import "UI/FRKNowPlayingSources.h"
#import "UI/FRKProfilePicker.h"
#import "UI/FRKDetailScreen.h"
#import "UI/FRKCodeScreen.h"
#import "UI/FRKAppliance.h"
