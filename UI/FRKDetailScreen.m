// FRKDetailScreen: artwork, text and a button row.

#import "FRKit.h"

@implementation FRKDetailButton
+ (instancetype)key:(NSString *)key title:(NSString *)title action:(void (^)(void))action {
    FRKDetailButton *b = [[self alloc] init];
    b.key = key; b.title = title; b.action = action;
    return b;
}
@end

@implementation FRKDetailScreen {
    UIImageView *_backdrop, *_poster;
    UILabel *_title, *_meta, *_tech, *_overview;
    UIView *_buttonBar;
    NSMutableArray *_labels;
    NSInteger _focus;
    NSURL *_shownBackdrop, *_shownPoster;
}

- (instancetype)init {
    if ((self = [super init])) _frkPosterSize = CGSizeMake(FRKP(280), FRKP(420));
    return self;
}

- (void)frkBuild {
    [super frkBuild];
    CGSize s = self.frkRoot.bounds.size;
    FRKTheme *t = [FRKTheme shared];
    _backdrop = [[UIImageView alloc] initWithFrame:self.frkRoot.bounds];
    _backdrop.contentMode = UIViewContentModeScaleAspectFill;
    _backdrop.clipsToBounds = YES;
    [self.frkRoot addSubview:_backdrop];
    UIView *dim = [[UIView alloc] initWithFrame:self.frkRoot.bounds];
    dim.backgroundColor = [FRKColorBG colorWithAlphaComponent:0.78];
    [self.frkRoot addSubview:dim];

    CGSize ps = _frkPosterSize;
    _poster = [[UIImageView alloc] initWithFrame:CGRectMake(FRKP(70), FRKP(90), ps.width, ps.height)];
    _poster.contentMode = UIViewContentModeScaleAspectFill;
    _poster.clipsToBounds = YES;
    _poster.backgroundColor = FRKColorCard;
    _poster.layer.cornerRadius = FRKP(4);
    [self.frkRoot addSubview:_poster];

    CGFloat x = FRKP(70) + ps.width + FRKP(50), w = s.width - x - FRKP(70);
    _title = FRKLabel(FRKLightFont(40), FRKColorText, 2);
    _title.frame = CGRectMake(x, FRKP(84), w, FRKP(100));
    [self.frkRoot addSubview:_title];
    _meta = FRKLabel(FRKFont(20), t.secondary, 1);
    [self.frkRoot addSubview:_meta];
    _tech = FRKLabel(FRKFont(16), FRKColorDim, 1);
    [self.frkRoot addSubview:_tech];
    _overview = FRKLabel(FRKFont(20), t.secondary, 0);
    [self.frkRoot addSubview:_overview];
    _buttonBar = [[UIView alloc] initWithFrame:CGRectMake(FRKP(70), s.height - FRKP(130), s.width - FRKP(140), FRKP(56))];
    [self.frkRoot addSubview:_buttonBar];
    _labels = [NSMutableArray array];
    [self frkRender];
}

- (FRKDetailButton *)frkFocusedButton {
    return _focus >= 0 && _focus < (NSInteger)_frkButtons.count ? _frkButtons[_focus] : nil;
}

- (void)setFrkButtons:(NSArray *)buttons {
    NSString *keep = self.frkFocusedButton.key;
    _frkButtons = [buttons copy];
    for (NSUInteger i = 0; keep && i < _frkButtons.count; i++)
        if ([[_frkButtons[i] key] isEqualToString:keep]) { _focus = i; break; }
}

- (void)frkRender {
    if (!_title) return;
    CGSize s = self.frkRoot.bounds.size;
    if (_frkBackdropURL && ![_frkBackdropURL isEqual:_shownBackdrop]) { _shownBackdrop = _frkBackdropURL; [FRKImages load:_frkBackdropURL into:_backdrop]; }
    if (_frkPosterURL && ![_frkPosterURL isEqual:_shownPoster]) { _shownPoster = _frkPosterURL; [FRKImages load:_frkPosterURL into:_poster]; }

    CGFloat x = _title.frame.origin.x, w = _title.frame.size.width, y = FRKP(84);
    _title.text = _frkTitle;
    CGFloat th = [_title sizeThatFits:CGSizeMake(w, FRKP(110))].height;
    _title.frame = CGRectMake(x, y, w, th); y += th + FRKP(12);
    _meta.text = _frkMeta;
    _meta.frame = CGRectMake(x, y, w, FRKP(26)); y += FRKP(32);
    _tech.text = _frkTech;
    _tech.frame = CGRectMake(x, y, w, FRKP(22)); y += FRKP(38);
    _overview.text = _frkOverview;
    CGFloat maxH = s.height - FRKP(160) - y;
    CGFloat oh = MIN(maxH, [_overview sizeThatFits:CGSizeMake(w, CGFLOAT_MAX)].height);
    _overview.frame = CGRectMake(x, y, w, MAX(0, oh));

    for (UIView *b in _labels) [b removeFromSuperview];
    [_labels removeAllObjects];
    CGFloat bx = 0, maxW = _buttonBar.bounds.size.width;
    for (FRKDetailButton *b in _frkButtons) {
        UILabel *l = FRKLabel(FRKFont(20), FRKColorText, 1);
        l.text = b.title; l.textAlignment = NSTextAlignmentCenter;
        CGFloat bw = MIN(FRKP(330), [l.text sizeWithAttributes:@{NSFontAttributeName: l.font}].width + FRKP(40));
        if (bx + bw > maxW) bw = MAX(0, maxW - bx);
        l.frame = CGRectMake(bx, 0, bw, _buttonBar.bounds.size.height);
        bx += bw + FRKP(14);
        [_buttonBar addSubview:l];
        [_labels addObject:l];
    }
    _focus = MAX(0, MIN(_focus, (NSInteger)_labels.count - 1));
    [self frkLight];
}

- (void)frkLight {
    FRKTheme *t = [FRKTheme shared];
    for (NSUInteger i = 0; i < _labels.count; i++) {
        UILabel *l = _labels[i];
        BOOL on = (NSInteger)i == _focus;
        FRKStyleFocus(l, on);
        l.layer.cornerRadius = FRKP(6);
        if (!on) l.layer.backgroundColor = [FRKColorCard colorWithAlphaComponent:0.9].CGColor;
        l.textColor = on ? t.focusText : FRKColorText;
    }
}

- (void)frkPress:(FRKDetailButton *)button { if (button.action) button.action(); }

- (BOOL)frkKey:(FRKKey)key repeat:(BOOL)isRepeat {
    if ([super frkKey:key repeat:isRepeat]) return YES;      // a frkOnKey block gets first say
    switch (key) {
        case FRKKeyLeft: if (_focus > 0) { _focus--; [self frkLight]; } return YES;
        case FRKKeyRight: if (_focus + 1 < (NSInteger)_labels.count) { _focus++; [self frkLight]; } return YES;
        case FRKKeyUp: case FRKKeyDown: return YES;
        case FRKKeySelect: if (self.frkFocusedButton) [self frkPress:self.frkFocusedButton]; return YES;
        case FRKKeyPlayPause: if (_frkButtons.count) [self frkPress:_frkButtons[0]]; return YES;
        default: return NO;
    }
}

@end
