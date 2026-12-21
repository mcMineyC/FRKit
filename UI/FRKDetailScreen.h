// FRKDetailScreen: a detail page for one item: dimmed backdrop, poster, title, meta and tech lines, synopsis,
// and a row of buttons (Play, Resume, track pickers...). See docs/components/Detail.md.
// Left/Right move between buttons, Select presses one, Play/Pause presses the first. Change the content at any
// time and call -frkRender.

#import "UI/FRKScreen.h"

@interface FRKDetailButton : NSObject
@property (nonatomic, copy) NSString *key, *title;
@property (nonatomic, copy) void (^action)(void);
+ (instancetype)key:(NSString *)key title:(NSString *)title action:(void (^)(void))action;
@end

@interface FRKDetailScreen : FRKScreen
@property (nonatomic) CGSize frkPosterSize;                 // 280x420 (poster); e.g. 400x225 for a 16:9 still. Before pushing
@property (nonatomic, strong) NSURL *frkBackdropURL, *frkPosterURL;
@property (nonatomic, copy) NSString *frkTitle;             // up to two lines
@property (nonatomic, copy) NSString *frkMeta, *frkTech, *frkOverview;
@property (nonatomic, copy) NSArray *frkButtons;            // FRKDetailButton; focus stays on the same key
@property (nonatomic, readonly) FRKDetailButton *frkFocusedButton;
- (void)frkRender;                                          // apply the properties above
- (void)frkPress:(FRKDetailButton *)button;                 // subclass hook; default runs its action
@end
