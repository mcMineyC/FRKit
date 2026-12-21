// FRKNowBar: a full-width "now playing" strip for a home screen. See docs/components/NowBar.md.
//
// Artwork (square, or 16:9 for video), a kicker line, title, subtitle, a time on the right, a progress bar,
// and a key hint shown while the bar has focus. Fill it yourself with -frkSetArt:..., or let it show
// FRKAudioQueue with -frkShowAudioQueue. It is a view: the screen decides when it has focus and forwards keys
// (-frkAudioKey:repeat: handles the music keys).

#import "UI/FRKScreen.h"
#import "Media/FRKAudioQueue.h"

@interface FRKNowBar : UIView
+ (CGFloat)frkHeight;                                    // 116 design points
@property (nonatomic, readonly) BOOL frkWide;           // showing 16:9 art
- (void)frkSetArt:(NSURL *)artURL wide:(BOOL)wide kicker:(NSString *)kicker title:(NSString *)title
         subtitle:(NSString *)subtitle time:(NSString *)time hint:(NSString *)hint progress:(double)fraction;
- (BOOL)frkShowAudioQueue;                              // NO (and nothing changed) when nothing is playing
- (BOOL)frkAudioKey:(FRKKey)key repeat:(BOOL)isRepeat;  // Play/Pause pauses, Left/Right skip; YES = handled
@property (nonatomic) BOOL frkLit;                      // has focus: outlined, hint shown
- (void)setFrkLit:(BOOL)lit animated:(BOOL)animated;
@end
