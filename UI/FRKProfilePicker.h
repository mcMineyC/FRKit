// FRKProfilePicker: a "Who's watching?" screen: a row of profile tiles and an Add tile.
// See docs/components/ProfilePicker.md.
//
// Each tile shows a picture (or a drawn avatar: a coloured square with the initial), the name, a detail line
// (e.g. the server), and a lock badge for PIN-protected profiles. Left/Right move, Select chooses (or adds),
// Play/Pause manages the focused profile. The row slides when it is wider than the screen.

#import "UI/FRKScreen.h"

#define FRKAvatarColorCount 12
// A drawn stand-in picture: a shaded rounded square in palette colour `color` with the name's initial. Cached.
UIImage *FRKAvatarImage(NSString *name, NSInteger color, CGSize px, CGFloat radius);
// A round padlock badge, drawn (AppleTV.app's fonts lack the glyph).
CALayer *FRKLockBadge(CGFloat size);

@interface FRKProfile : NSObject
@property (nonatomic, copy) NSString *key;              // stable id: focus stays on it across reloads
@property (nonatomic, copy) NSString *name, *detail;
@property (nonatomic, strong) NSURL *imageURL;          // nil: the drawn avatar only
@property (nonatomic) NSInteger colorIndex;             // drawn avatar's palette entry
@property (nonatomic) BOOL locked;                      // lock badge
@property (nonatomic) BOOL alert;                       // detail in the accent colour, picture dimmed (e.g. signed out)
@property (nonatomic, strong) id object;                // your model object
+ (instancetype)profileWithKey:(NSString *)key name:(NSString *)name detail:(NSString *)detail;
@end

@interface FRKProfileTile : UIView
+ (CGSize)frkSize;
// profile nil: the Add tile (outlined square with a plus).
- (instancetype)initWithProfile:(FRKProfile *)profile addTitle:(NSString *)title addDetail:(NSString *)detail;
@property (nonatomic, readonly) FRKProfile *frkProfile;
- (void)setFrkLit:(BOOL)lit animated:(BOOL)animated;
@end

@interface FRKProfilePicker : FRKScreen
@property (nonatomic, copy) NSString *frkLogoText;          // small dim text at the top left
@property (nonatomic, copy) NSString *frkHeading;           // "Who's watching?"
@property (nonatomic, copy) NSString *frkEmptyHeading;      // when there are no profiles; nil = frkHeading
@property (nonatomic, copy) NSString *frkHint, *frkEmptyHint;   // bottom line
@property (nonatomic) BOOL frkShowsAddTile;                 // YES
@property (nonatomic, copy) NSString *frkAddTitle, *frkAddDetail;   // "Add Profile"
@property (nonatomic, copy) NSString *frkFocusKey;          // profile key to focus ("+" = the Add tile)
@property (nonatomic, readonly) FRKProfile *frkFocusedProfile;     // nil on the Add tile

@property (nonatomic, copy) NSArray *(^frkProfilesBlock)(void);                       // array of FRKProfile
@property (nonatomic, copy) void (^frkOnChoose)(FRKProfilePicker *picker, FRKProfile *profile);
@property (nonatomic, copy) void (^frkOnAdd)(FRKProfilePicker *picker);
@property (nonatomic, copy) void (^frkOnManage)(FRKProfilePicker *picker, FRKProfile *profile);  // Play/Pause
- (void)frkReload;                                          // rebuild the tiles (runs on every appear)

// Subclass hooks; the defaults call the blocks.
- (NSArray *)frkProfiles;
- (void)frkChoose:(FRKProfile *)profile;
- (void)frkAdd;
- (void)frkManage:(FRKProfile *)profile;
@end
