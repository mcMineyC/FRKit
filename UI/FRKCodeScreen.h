// FRKCodeScreen: "enter this code on another device" sign-in (Quick Connect, device pairing).
// See docs/components/CodeScreen.md.
//
// On appear it asks frkOnStart for a code and shows it large, with instructions; then it calls frkOnPoll every
// frkPollInterval seconds until the poll says it is done. Polls never overlap, and stop when the screen goes.

#import "UI/FRKScreen.h"

@interface FRKCodeScreen : FRKScreen
@property (nonatomic, copy) NSString *frkTitle;             // "Quick Connect"
@property (nonatomic, copy) NSString *frkMessage;           // instructions under the code
@property (nonatomic) NSTimeInterval frkPollInterval;       // 3
// Get a code: call show(code, nil), or show(nil, error text) to say it's unavailable.
@property (nonatomic, copy) void (^frkOnStart)(FRKCodeScreen *screen, void (^show)(NSString *code, NSString *error));
// Check once: call done(YES) when finished (polling stops), done(NO) to keep waiting.
@property (nonatomic, copy) void (^frkOnPoll)(FRKCodeScreen *screen, void (^done)(BOOL finished));
@property (nonatomic, readonly, copy) NSString *frkCode;
- (void)frkRestart;                                         // ask for a new code
@end
