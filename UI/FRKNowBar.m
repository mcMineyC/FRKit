// FRKNowBar: the now-playing strip.

#import "FRKit.h"

@implementation FRKNowBar {
    UIImageView *_art;
    UILabel *_kicker, *_title, *_sub, *_time, *_hint;
    UIView *_track, *_fill;
    NSURL *_shownArt;
    NSData *_shownData;
    BOOL _laidOut, _named;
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
    _frkSource = nil;
    BOOL relayout = wide != _frkWide;
    if (relayout) [self frkLayout:wide];
    if (relayout || !(artURL == _shownArt || [artURL isEqual:_shownArt])) {
        _shownArt = artURL;
        _shownData = nil;
        [FRKImages load:artURL into:_art];          // nil clears it, and drops a load still under way
    }
    _kicker.text = kicker; _title.text = title; _sub.text = subtitle; _time.text = time; _hint.text = hint;
    CGFloat tw = _track.bounds.size.width;
    _fill.frame = CGRectMake(0, 0, tw * MAX(0, MIN(1, isfinite(fraction) ? fraction : 0)), _track.bounds.size.height);
}

- (BOOL)frkShowAudioQueue {
    FRKMediaSession *s = [FRKMediaCenter session:[FRKAudioQueue shared].sourceIdentifier];
    if (!s || s.status.state == FRKMediaStopped) return NO;
    [self frkShowSession:s named:NO];
    return YES;
}

- (void)frkShowSession:(FRKMediaSession *)session named:(BOOL)named {
    FRKMediaStatus *st = session.status;
    FRKMediaInfo *info = st.info;
    _named = named;
    NSString *sub = info.artist.length && info.album.length ? [NSString stringWithFormat:@"%@  ·  %@", info.artist, info.album]
                  : info.artist.length ? info.artist : info.album;
    double pos = MAX(0, st.position), dur = st.duration;
    NSMutableArray *kicker = [NSMutableArray array];
    if (named) [kicker addObject:session.name.uppercaseString];
    [kicker addObject:st.state == FRKMediaLoading ? @"LOADING" : st.state == FRKMediaPaused ? @"PAUSED" : named ? @"PLAYING" : @"NOW PLAYING"];
    if (st.count > 0) [kicker addObject:[NSString stringWithFormat:@"%ld OF %ld", (long)st.index + 1, (long)st.count]];
    NSString *hint = [@"Select: Open      Play/Pause: " stringByAppendingString:session.active ? @"Pause" : @"Play"];
    if ([session can:FRKMediaNext]) hint = [hint stringByAppendingString:@"      ◀\uFE0E ▶\uFE0E Skip"];
    [self frkSetArt:info.artURL wide:st.video kicker:[kicker componentsJoinedByString:@"   ·   "]
              title:info.title.length ? info.title : session.name subtitle:sub
               time:dur > 0 ? [NSString stringWithFormat:@"%@ / %@", FRKClockString(pos), FRKClockString(dur)]
                            : st.position >= 0 ? FRKClockString(pos) : @""
               hint:hint progress:dur > 0 ? pos / dur : 0];
    if (info.artworkData && info.artworkData != _shownData) _art.image = [UIImage imageWithData:info.artworkData];
    else if (!info.artworkData && _shownData && !info.artURL) _art.image = nil;
    _shownData = info.artworkData;
    _frkSource = session.identifier;
}

- (BOOL)frkAudioKey:(FRKKey)key repeat:(BOOL)isRepeat {
    FRKMediaSession *s = [FRKMediaCenter session:_frkSource];
    if (!s || s.status.state == FRKMediaStopped) return NO;
    switch (key) {
        case FRKKeyPlayPause:
            if (!isRepeat && [s togglePause] && (s = [FRKMediaCenter session:_frkSource])) [self frkShowSession:s named:_named];
            return YES;
        case FRKKeyLeft: case FRKKeyRew: if (!isRepeat) [s send:FRKMediaPrevious value:0]; return YES;
        case FRKKeyRight: case FRKKeyFwd: if (!isRepeat) [s send:FRKMediaNext value:0]; return YES;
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
