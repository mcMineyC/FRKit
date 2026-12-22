// FRKit core: runtime start-up, logging, theme and metrics.
// See docs/02-architecture.md and docs/07-theming-and-images.md.

#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "FRKBackRow.h"

// ---- logging -----------------------------------------------------------------
// Writes to NSLog and, once FRKRuntimeStart has run, to the app's log file.
void FRKLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);

// ---- runtime -----------------------------------------------------------------
@interface FRKConfig : NSObject
// Short identifier, e.g. @"MyApp". Everything below derives from it unless set.
@property (nonatomic, copy) NSString *appName;
@property (nonatomic, copy) NSString *displayName;      // appName; how the app is called in Now Playing, e.g. @"My App"
@property (nonatomic, copy) NSString *logPath;          // /var/mobile/Library/Logs/<appName>.log
@property (nonatomic, copy) NSString *bootGuardPath;    // /var/mobile/Library/Caches/<appName>.boot
@property (nonatomic, copy) NSString *debugPrefix;      // lowercased appName; files are Caches/<prefix>debug, <prefix>cmd ...
@property (nonatomic, copy) NSString *imageCacheName;   // <appName>Images (disk cache folder of FRKImages)
// While one of the app's screens is open, Now Playing doesn't open by itself, for any app. YES by default; may be
// changed at any time. See FRKMediaCenter.openingInhibitor.
@property (nonatomic) BOOL inhibitsNowPlaying;
// The screen "Open <app>" in Now Playing pushes when the app isn't open; default the appliance's root screen.
@property (nonatomic, copy) BRController *(^makeHomeScreen)(void);
@property (nonatomic) NSInteger maxBootFailures;        // 3: loads that did not survive 30 s before the app disables itself
+ (instancetype)configWithAppName:(NSString *)appName;
@end

// Call once from an `__attribute__((constructor))` function in the appliance bundle.
// - boot-loop guard (the app stays inert after `maxBootFailures` crashed starts)
// - re-parents FRKScreen, FRKAppliance and FRKApplianceInfo onto the real BackRow classes
// - installs the uncaught-exception logger, starts the debug channel if its flag file exists
// `extra` (optional) runs before the toolkit is marked ready; use FRK_REPARENT there for your own
// direct BackRow subclasses. Returns NO when the app must stay inert.
BOOL FRKRuntimeStart(FRKConfig *config, BOOL (^extra)(void));
BOOL FRKRuntimeReady(void);
FRKConfig *FRKRuntimeConfig(void);
NSBundle *FRKBundle(void);                      // the appliance bundle
BRControllerStack *FRKApplicationStack(void);   // the stack of the Apple TV UI (may be nil)

// Wakes the display and dismisses the screensaver.
void FRKWake(void);

// objc2 class layout: { isa, superclass, ... }. Overwrites the superclass of a class that is still
// unrealized. Use through FRK_REPARENT(MyClass, BRSuperclass).
BOOL FRKReparent(void *clsSym, void *metaSym, const char *name, const char *superName);
#define FRK_REPARENT(cls, sup) ({ \
    extern void *frk_c_##cls __asm("_OBJC_CLASS_$_" #cls); \
    extern void *frk_m_##cls __asm("_OBJC_METACLASS_$_" #cls); \
    FRKReparent(&frk_c_##cls, &frk_m_##cls, #cls, #sup); })

// ---- formatting --------------------------------------------------------------
NSString *FRKString(id value);                  // nil-safe: strings as they are, numbers' stringValue, anything else @""
NSString *FRKClockString(double seconds);       // 83 -> "1:23", 3725 -> "1:02:05"
NSString *FRKDurationString(double seconds);    // rounded to minutes: 300 -> "5m", 6720 -> "1h 52m"; never under "1m"

// ---- theme & metrics ---------------------------------------------------------
// All layout is authored for a 1280x720 canvas and scaled to the real interface.
//
// A theme is a set of colour roles, a focus style and fonts. Pick or generate one, change any property, and
// install it after FRKRuntimeStart, before screens are built:
//
//   [FRKTheme use:[FRKTheme themeWithAccent:FRKRGB(0x2bb673)]];
//
// To add your own, write a method that starts from any of these. See docs/09-themes.md (with screenshots).
typedef NS_ENUM(NSInteger, FRKFocusStyle) {
    FRKFocusFill,           // focused rows are filled with the accent
    FRKFocusOutline,        // stock Settings: dark fill, white outline, soft glow
};

@interface FRKTheme : NSObject
+ (FRKTheme *)shared;                           // the theme in use; jellyfinTheme until +use: is called
+ (void)use:(FRKTheme *)theme;                  // affects views built from now on

// Every call returns a new theme that you may change.
+ (instancetype)jellyfinTheme;                  // JellyfinTV: near-black surfaces, Jellyfin blue. The default
+ (instancetype)settingsTheme;                  // stock Settings: black and white, outlined focus
+ (instancetype)themeWithAccent:(UIColor *)accent;          // neutral blue-black surfaces, like SendspinTV
+ (instancetype)tintedThemeWithAccent:(UIColor *)accent;    // surfaces tinted with the accent, like WireGuardTV

@property (nonatomic, strong) UIColor *background, *card, *accent, *text, *dim;
@property (nonatomic, strong) UIColor *bar;                 // fill of sliders, progress bars, toggles; nil = accent
@property (nonatomic, strong) UIColor *cardFocused;         // focused form fields and sliders
@property (nonatomic, strong) UIColor *accentText;          // the accent, readable as text on the background
@property (nonatomic, strong) UIColor *focusText, *focusSecondary;  // title and value on a focused (filled) item
@property (nonatomic, strong) UIColor *rowText, *secondary; // title and value of an unfocused row
@property (nonatomic, strong) UIColor *border;              // outline of dialog cards
@property (nonatomic, strong) UIColor *danger, *dangerText; // destructive button; destructive and error text
@property (nonatomic, strong) UIColor *iconTile, *iconGlyph;    // icon tile of FRKListScreen, and what you draw in it
@property (nonatomic) FRKFocusStyle focusStyle;             // rows (FRKRows, FRKMenu, FRKList) and FRKStyleFocus
// Named fonts on purpose: the system UI font has no usable glyphs inside AppleTV.app on 8.4.x.
@property (nonatomic, copy) NSString *regularFontName, *mediumFontName, *lightFontName;
@property (nonatomic) CGFloat designHeight;     // 720
- (void)useSettingsLook;                        // same as [FRKTheme use:[FRKTheme settingsTheme]]
@end

CGSize FRKScreenSize(void);
CGFloat FRKP(CGFloat v);                        // scale a 720p design value
UIFont *FRKFont(CGFloat size);                  // size in 720p points
UIFont *FRKBoldFont(CGFloat size);
UIFont *FRKLightFont(CGFloat size);
UIColor *FRKRGB(uint32_t hex);
UILabel *FRKLabel(UIFont *font, UIColor *color, NSInteger lines);
// Draws the theme's row focus (focusStyle) on any view. NO clears it.
void FRKStyleFocus(UIView *view, BOOL focused);
// A shape layer for a glyph drawn in a 100x100 box, scaled (aspect fit, centered) into frame. The system
// font has no usable symbol glyphs inside AppleTV.app, so draw them. Set fill/stroke on the result.
CAShapeLayer *FRKGlyphLayer(CGRect frame, UIBezierPath *unitPath);

#define FRKColorBG     ([FRKTheme shared].background)
#define FRKColorCard   ([FRKTheme shared].card)
#define FRKColorAccent ([FRKTheme shared].accent)
#define FRKColorText   ([FRKTheme shared].text)
#define FRKColorDim    ([FRKTheme shared].dim)
