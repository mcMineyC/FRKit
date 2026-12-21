// FRKNowBar: the now-playing strip.

#import "FRKit.h"

@implementation FRKNowBar {
    UIImageView *_art;
    UILabel *_kicker, *_title, *_sub, *_time, *_hint;
    UIView *_track, *_fill;
    NSURL *_shownArt;
    BOOL _laidOut;
}

+ (CGFloat)frkHeight { return FRKP(116); }

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        FRKTheme *t = [FRKTheme shared];
        self.backgroundColor = FRKColorCard;
        self.layer.cornerRadius = FRKP(6);
        self.layer.borderColor = t.focusText.CGColor;
        self.clipsToBounds = YES;
        _art = [[UIImageView alloc] init];
        _art.contentMode = UIViewContentModeScaleAspectFill;
        _art.clipsToBounds = YES;
        _art.backgroundColor = FRKColorBG;
        _art.layer.cornerRadius = FRKP(4);
        [self addSubview:_art];
        _kicker = FRKLabel(FRKBoldFont(14), t.accentText, 1);
        [self addSubview:_kicker];
        _title = FRKLabel(FRKFont(24), FRKColorText, 1);
        [self addSubview:_title];
        _sub = FRKLabel(FRKFont(17), FRKColorDim, 1);
        [self addSubview:_sub];
        _time = FRKLabel(FRKFont(18), FRKColorText, 1);
        _time.textAlignment = NSTextAlignmentRight;
        [self addSubview:_time];
        _hint = FRKLabel(FRKFont(15), FRKColorDim, 1);
        _hint.textAlignment = NSTextAlignmentRight;
        _hint.hidden = YES;
        [self addSubview:_hint];
        _track = [[UIView alloc] init];
        _track.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.18];
        _track.layer.cornerRadius = FRKP(2);
        [self addSubview:_track];
        _fill = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 0, FRKP(4))];
        _fill.backgroundColor = t.bar;
        _fill.layer.cornerRadius = FRKP(2);
        [_track addSubview:_fill];
        [self frkLayout:NO];
    }
    return self;
}

// Square art for music, a 16:9 still for video; the text follows the art.
- (void)frkLayout:(BOOL)wide {
    _frkWide = wide;
    _laidOut = YES;
    CGFloat h = self.bounds.size.height, w = self.bounds.size.width, pad = FRKP(12), as = h - 2 * pad;
    CGFloat aw = wide ? round(as * 16 / 9) : as;
    _art.frame = CGRectMake(pad, pad, aw, as);
    CGFloat x = pad + aw + FRKP(20), rw = FRKP(420), tw = w - x - rw - FRKP(20);
    _kicker.frame = CGRectMake(x, pad + FRKP(2), tw, FRKP(18));
    _title.frame = CGRectMake(x, pad + FRKP(22), tw, FRKP(32));
    _sub.frame = CGRectMake(x, pad + FRKP(56), tw, FRKP(22));
    _time.frame = CGRectMake(w - rw - FRKP(20), pad + FRKP(14), rw, FRKP(26));
    _hint.frame = CGRectMake(w - rw - FRKP(20), pad + FRKP(50), rw, FRKP(22));
    _track.frame = CGRectMake(x, h - pad - FRKP(6), w - x - FRKP(20), FRKP(4));
}

- (void)frkSetArt:(NSURL *)artURL wide:(BOOL)wide kicker:(NSString *)kicker title:(NSString *)title
         subtitle:(NSString *)subtitle time:(NSString *)time hint:(NSString *)hint progress:(double)fraction {
    BOOL relayout = wide != _frkWide;
    if (relayout) [self frkLayout:wide];
    if (relayout || !(artURL == _shownArt || [artURL isEqual:_shownArt])) {
        _shownArt = artURL;
        _art.image = nil;
        if (artURL) [FRKImages load:artURL into:_art];
    }
    _kicker.text = kicker; _title.text = title; _sub.text = subtitle; _time.text = time; _hint.text = hint;
    CGFloat tw = _track.bounds.size.width;
    _fill.frame = CGRectMake(0, 0, tw * MAX(0, MIN(1, isfinite(fraction) ? fraction : 0)), _track.bounds.size.height);
}

- (BOOL)frkShowAudioQueue {
    FRKAudioQueue *q = [FRKAudioQueue shared];
    id cur = q.current;
    if (!cur) return NO;
    FRKMediaInfo *info = [q infoFor:cur];
    NSString *sub = info.artist.length && info.album.length ? [NSString stringWithFormat:@"%@  ·  %@", info.artist, info.album]
                  : info.artist.length ? info.artist : info.album;
    double pos = q.position, dur = q.duration;
    NSString *state = q.loading ? @"LOADING" : q.paused ? @"PAUSED" : @"NOW PLAYING";
    [self frkSetArt:info.artURL wide:NO
             kicker:[NSString stringWithFormat:@"%@   ·   %ld OF %lu", state, (long)q.index + 1, (unsigned long)q.queue.count]
              title:info.title subtitle:sub
               time:dur > 0 ? [NSString stringWithFormat:@"%@ / %@", FRKClockString(pos), FRKClockString(dur)] : FRKClockString(pos)
               hint:[NSString stringWithFormat:@"Select: Open      Play/Pause: %@      ◀\uFE0E ▶\uFE0E Skip", q.paused ? @"Play" : @"Pause"]
           progress:dur > 0 ? pos / dur : 0];
    return YES;
}

- (BOOL)frkAudioKey:(FRKKey)key repeat:(BOOL)isRepeat {
    FRKAudioQueue *q = [FRKAudioQueue shared];
    if (!q.current) return NO;
    switch (key) {
        case FRKKeyPlayPause: [q togglePause]; [self frkShowAudioQueue]; return YES;
        case FRKKeyLeft: if (!isRepeat) [q previous]; return YES;
        case FRKKeyRight: if (!isRepeat) [q next]; return YES;
        default: return NO;
    }
}

- (void)setFrkLit:(BOOL)lit { [self setFrkLit:lit animated:NO]; }

- (void)setFrkLit:(BOOL)lit animated:(BOOL)animated {
    _frkLit = lit;
    self.layer.borderWidth = lit ? FRKP(3) : 0;
    self.backgroundColor = lit ? [FRKTheme shared].cardFocused : FRKColorCard;
    _hint.hidden = !lit;
}

@end
