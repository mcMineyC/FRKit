// FRKNowPlayingView: one FRKMediaCenter source, drawn in a view.

#import "FRKit.h"

@implementation FRKNowPlayingView {
    UIView *_tint, *_dim, *_content, *_barBack, *_barFill, *_custom;
    UIImageView *_backdrop, *_art;
    UILabel *_title, *_artist, *_album, *_status, *_elapsed, *_remaining, *_footer, *_hint, *_placeholder, *_sources;
    CGRect _artFrame;
    NSTimer *_timer;
    NSString *_shownText, *_shownError, *_customSource;
    id _shownArt;                   // the NSURL or NSData in _art
    BOOL _hadTrack, _running;
    // Left/Right: a tap changes track, holding seeks.
    FRKKey _held;
    BOOL _holdSeeking;
    double _seekTarget;
    int _seekStreak;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.clipsToBounds = YES;
        _frkCompact = frame.size.width < FRKScreenSize().width * 0.75;
        _frkFollowsOthers = !_frkCompact;
        if (_frkCompact) [self frkBuildCompact]; else [self frkBuildFull];
        _content.hidden = YES;
    }
    return self;
}

- (UILabel *)frkLabel:(UIFont *)font color:(UIColor *)color lines:(NSInteger)lines {
    UILabel *l = FRKLabel(font, color, lines);
    [_content addSubview:l];
    return l;
}

- (void)frkBuildArt:(CGRect)frame note:(CGFloat)size {
    _artFrame = frame;
    _art = [[UIImageView alloc] initWithFrame:frame];
    _art.contentMode = UIViewContentModeScaleAspectFill;
    _art.clipsToBounds = YES;
    _art.backgroundColor = FRKColorCard;
    _art.layer.cornerRadius = FRKP(6);
    _placeholder = FRKLabel(FRKLightFont(size), [FRKColorDim colorWithAlphaComponent:0.5], 1);
    _placeholder.text = @"♪";
    _placeholder.textAlignment = NSTextAlignmentCenter;
    [_content addSubview:_art];
    [_art addSubview:_placeholder];
}

- (void)frkBuildBar:(CGRect)frame {
    _barBack = [[UIView alloc] initWithFrame:frame];
    _barBack.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.25];
    _barBack.layer.cornerRadius = frame.size.height / 2;
    [_content addSubview:_barBack];
    _barFill = [[UIView alloc] initWithFrame:CGRectMake(frame.origin.x, frame.origin.y, 0, frame.size.height)];
    _barFill.layer.cornerRadius = frame.size.height / 2;
    [_content addSubview:_barFill];
}

// For a corner of your own screen: artwork, three lines of text and the progress bar, on whatever is behind it.
- (void)frkBuildCompact {
    CGSize s = self.bounds.size;
    _content = [[UIView alloc] initWithFrame:self.bounds];
    [self addSubview:_content];
    CGFloat bottom = FRKP(34), as = floor(MIN(s.height - bottom - FRKP(10), s.width * 0.4)), x = as + FRKP(20), w = s.width - x;
    [self frkBuildArt:CGRectMake(0, 0, as, as) note:MAX(30, as / FRKP(1) * 0.3)];
    _status = [self frkLabel:FRKFont(15) color:FRKColorDim lines:1];
    _status.frame = CGRectMake(x, 0, w, FRKP(20));
    _title = [self frkLabel:FRKFont(22) color:FRKColorText lines:1];
    _artist = [self frkLabel:FRKFont(18) color:[FRKTheme shared].secondary lines:1];
    _album = [self frkLabel:FRKFont(16) color:FRKColorDim lines:1];
    CGFloat by = s.height - bottom;
    [self frkBuildBar:CGRectMake(0, by, s.width, FRKP(4))];
    _elapsed = [self frkLabel:FRKFont(15) color:FRKColorDim lines:1];
    _elapsed.frame = CGRectMake(0, by + FRKP(9), s.width / 2, FRKP(20));
    _remaining = [self frkLabel:FRKFont(15) color:FRKColorDim lines:1];
    _remaining.textAlignment = NSTextAlignmentRight;
    _remaining.frame = CGRectMake(s.width / 2, by + FRKP(9), s.width / 2, FRKP(20));
}

- (void)frkBuildFull {
    CGRect full = self.bounds;
    CGSize s = full.size;
    FRKTheme *t = [FRKTheme shared];
    _tint = [[UIView alloc] initWithFrame:full];
    [self addSubview:_tint];
    _backdrop = [[UIImageView alloc] initWithFrame:CGRectInset(full, -FRKP(60), -FRKP(60))];
    _backdrop.contentMode = UIViewContentModeScaleAspectFill;
    _backdrop.layer.magnificationFilter = kCAFilterTrilinear;
    [self addSubview:_backdrop];
    _dim = [[UIView alloc] initWithFrame:full];
    [self addSubview:_dim];
    _content = [[UIView alloc] initWithFrame:full];
    [self addSubview:_content];

    CGFloat as = FRKP(420), ax = FRKP(100), ay = floor((s.height - as) / 2) - FRKP(20);
    [self frkBuildArt:CGRectMake(ax, ay, as, as) note:120];

    CGFloat x = ax + as + FRKP(60), w = s.width - x - FRKP(90);
    UILabel *(^label)(UIFont *, UIColor *, NSInteger) = ^UILabel *(UIFont *font, UIColor *color, NSInteger lines) {
        UILabel *l = FRKLabel(font, color, lines);
        [self->_content addSubview:l];
        return l;
    };
    _status = label(FRKFont(17), FRKColorDim, 1);
    _status.frame = CGRectMake(x, ay + FRKP(10), w, FRKP(24));
    _title = label(FRKLightFont(40), FRKColorText, 2);
    _artist = label(FRKFont(24), t.secondary, 1);
    _album = label(FRKFont(20), FRKColorDim, 1);
    CGFloat by = ay + as - FRKP(70);
    [self frkBuildBar:CGRectMake(x, by, w, FRKP(6))];
    _elapsed = label(FRKFont(18), FRKColorText, 1);
    _elapsed.frame = CGRectMake(x, by + FRKP(16), FRKP(200), FRKP(24));
    _remaining = label(FRKFont(18), FRKColorText, 1);
    _remaining.textAlignment = NSTextAlignmentRight;
    _remaining.frame = CGRectMake(x + w - FRKP(200), by + FRKP(16), FRKP(200), FRKP(24));
    _footer = label(FRKFont(18), FRKColorDim, 2);
    _sources = label(FRKFont(17), FRKColorDim, 1);
    _sources.frame = CGRectMake(ax, FRKP(48), s.width - 2 * ax, FRKP(24));

    _hint = FRKLabel(FRKFont(15), FRKColorDim, 1);
    _hint.textAlignment = NSTextAlignmentCenter;
    _hint.frame = CGRectMake(FRKP(60), s.height - FRKP(50), s.width - FRKP(120), FRKP(20));
    [self addSubview:_hint];
}

- (void)dealloc { [_timer invalidate]; [[NSNotificationCenter defaultCenter] removeObserver:self]; }

- (void)frkStart {
    if (_running) return;
    _running = YES;
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(frkRender) name:FRKMediaChanged object:nil];
    _timer = [NSTimer scheduledTimerWithTimeInterval:0.5 target:self selector:@selector(frkUpdateProgress) userInfo:nil repeats:YES];
    if ([_custom respondsToSelector:@selector(frkStart)]) [(id)_custom frkStart];
    [self frkRender];
}

- (void)frkStop {
    if (!_running) return;
    _running = NO;
    [[NSNotificationCenter defaultCenter] removeObserver:self name:FRKMediaChanged object:nil];
    [_timer invalidate]; _timer = nil;
    [self frkStopHold];
    if ([_custom respondsToSelector:@selector(frkStop)]) [(id)_custom frkStop];
}

- (void)frkStopHold { _held = FRKKeyNone; _holdSeeking = NO; }
- (void)setFrkHint:(NSString *)hint { _frkHint = [hint copy]; if (_running) [self frkRender]; }
- (void)frkSay:(NSString *)text { if (_frkOnToast) _frkOnToast(text); }

- (void)setFrkSource:(NSString *)identifier {
    if (identifier && [identifier isEqualToString:_frkSource]) return;
    _frkSource = [identifier copy];
    _hadTrack = NO;
    _shownError = nil;
    [self frkStopHold];
    if (_running) [self frkRender];
}

// The session on screen. Moves on to another source when there's no reason to stay with this one.
- (FRKMediaSession *)frkSession {
    FRKMediaSession *s = [FRKMediaCenter session:_frkSource];
    if (s && (s.status.state != FRKMediaStopped || s.status.error.length)) return s;
    FRKMediaSession *other = _frkFollowsOthers ? [FRKMediaCenter current] : nil;
    if (!other || (_hadTrack && !other.active)) return nil;
    [self frkStopHold];
    _hadTrack = NO;
    _shownError = nil;
    _frkSource = other.identifier;
    return other;
}

// A source may bring its own view. It covers ours.
- (void)frkRenderCustom:(FRKMediaSession *)s {
    if ([_customSource isEqualToString:s.identifier]) return;
    if (_running && [_custom respondsToSelector:@selector(frkStop)]) [(id)_custom frkStop];
    [_custom removeFromSuperview];
    _customSource = s.identifier;
    _custom = s && !_frkCompact ? [s makeView:self.bounds] : nil;
    if (!_custom) return;
    [self addSubview:_custom];
    if (_running && [_custom respondsToSelector:@selector(frkStart)]) [(id)_custom frkStart];
}

- (void)frkRender {
    FRKMediaSession *s = [self frkSession];
    FRKMediaStatus *st = s.status;
    if (!s || st.state == FRKMediaStopped) { [self frkRenderEmpty:st.error]; return; }
    _hadTrack = YES;
    if (_frkOnShow) _frkOnShow(s);
    [self frkRenderCustom:s];
    _content.hidden = _custom != nil;
    [self frkRenderArt:st];
    [self frkRenderText:st];
    if (!_frkCompact) [self frkRenderFrame:s];
    if (st.error.length && ![st.error isEqualToString:_shownError])
        [self frkSay:[@"Skipped a song that wouldn't play: " stringByAppendingString:st.error]];
    _shownError = st.error;
    [self frkShowProgress:s];
}

// What only the full size has: the sources line, the footer and the hint.
- (void)frkRenderFrame:(FRKMediaSession *)s {
    FRKMediaStatus *st = s.status;
    [self frkRenderSources];
    NSMutableArray *foot = [NSMutableArray array];
    if (st.origin.length) [foot addObject:st.origin];
    if (st.upNext.length) [foot addObject:[@"Up next:  " stringByAppendingString:st.upNext]];
    if (st.muted) [foot addObject:@"Muted"];
    else if (st.volume >= 0) [foot addObject:[NSString stringWithFormat:@"Volume %ld%%", (long)st.volume]];
    if (foot.count > 2) foot = [@[[[foot subarrayWithRange:NSMakeRange(0, foot.count - 1)] componentsJoinedByString:@"   ·   "], foot.lastObject] mutableCopy];
    _footer.text = [foot componentsJoinedByString:@"\n"];
    CGFloat w = _status.frame.size.width;
    _footer.frame = CGRectMake(_status.frame.origin.x, CGRectGetMaxY(_artFrame) + FRKP(4), w,
                               MIN(FRKP(48), [_footer sizeThatFits:CGSizeMake(w, FRKP(60))].height));
    _hint.text = _frkHint ?: [self frkDefaultHint:s];
}

- (void)frkRenderEmpty:(NSString *)error {
    if (_frkOnEmpty && _frkOnEmpty(error, _hadTrack)) return;       // it is about to go away: leave the last track up
    [self frkRenderCustom:nil];
    _content.hidden = YES;
    _backdrop.image = nil;
    _shownArt = nil;
    _tint.backgroundColor = FRKColorBG;
    _hint.text = _frkHint ?: @"Hold Play/Pause: Options      Menu: Back";
}

- (void)frkRenderArt:(FRKMediaStatus *)st {
    FRKMediaInfo *info = st.info;
    CGRect f = _artFrame;
    if (st.video) { f.size.height = round(f.size.width * 9 / 16); f.origin.y += (_artFrame.size.height - f.size.height) / 2; }
    _art.frame = f;
    _placeholder.frame = _art.bounds;
    _placeholder.hidden = _art.image != nil;
    UIColor *tint = st.tint ?: FRKColorBG;
    if (![_tint.backgroundColor isEqual:tint]) [UIView animateWithDuration:0.8 animations:^{ self->_tint.backgroundColor = tint; }];
    _barFill.backgroundColor = st.accent ?: [FRKTheme shared].bar;

    id art = info.artworkData ?: info.artURL;
    if (art == _shownArt || ([art isKindOfClass:[NSURL class]] && [art isEqual:_shownArt])) return;
    _shownArt = art;
    if (!info.artworkData) {
        // FRKImages keeps an image view to its latest request, so a slow old load can't land here.
        [FRKImages load:info.artURL into:_art];
        if (_backdrop) [FRKImages load:info.backdropURL ?: info.artURL into:_backdrop];     // none when compact
        _backdrop.alpha = 1;
        _dim.backgroundColor = [FRKColorBG colorWithAlphaComponent:0.86];
        return;
    }
    UIImage *img = [UIImage imageWithData:info.artworkData], *soft = nil;
    if (img) {
        // Shrunk to a few pixels and stretched back up: a soft backdrop without a blur filter (none is cheap on the A5).
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(16, 16), YES, 1);
        [img drawInRect:CGRectMake(0, 0, 16, 16)];
        soft = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
    }
    [FRKImages load:nil into:_art];
    if (_backdrop) [FRKImages load:nil into:_backdrop];
    _art.alpha = 1;                         // a load that was fading in may have left it
    _placeholder.hidden = img != nil;
    _backdrop.alpha = 0.45;
    _dim.backgroundColor = [FRKColorBG colorWithAlphaComponent:0.55];
    [UIView transitionWithView:_art duration:0.4 options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{ self->_art.image = img; } completion:nil];
    if (_backdrop) [UIView transitionWithView:_backdrop duration:0.8 options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{ self->_backdrop.image = soft; } completion:nil];
}

- (void)frkRenderText:(FRKMediaStatus *)st {
    FRKMediaInfo *info = st.info;
    NSMutableArray *album = [NSMutableArray array];
    if (info.album.length) [album addObject:info.album];
    if (info.detail.length) [album addObject:info.detail];
    NSString *albumLine = [album componentsJoinedByString:@"  ·  "];
    NSString *key = [NSString stringWithFormat:@"%@\n%@\n%@\n%@\n%ld", _frkSource, info.title, info.artist, albumLine, (long)st.index];
    if ([key isEqualToString:_shownText]) return;
    _shownText = key;
    _holdSeeking = NO;                      // another track: the seek was for the old one
    CGFloat x = _status.frame.origin.x, w = _status.frame.size.width, y = CGRectGetMaxY(_status.frame) + (_frkCompact ? FRKP(6) : FRKP(12));
    _title.text = info.title.length ? info.title : @"Unknown title";
    CGFloat th = [_title sizeThatFits:CGSizeMake(w, _frkCompact ? FRKP(28) : FRKP(110))].height;
    _title.frame = CGRectMake(x, y, w, th); y += th + (_frkCompact ? FRKP(4) : FRKP(10));
    _artist.text = info.artist;
    _artist.frame = CGRectMake(x, y, w, FRKP(30)); y += info.artist.length ? (_frkCompact ? FRKP(28) : FRKP(36)) : 0;
    _album.text = albumLine;
    _album.frame = CGRectMake(x, y, w, FRKP(26));
}

// With more than one source: a line that names them all, this one highlighted.
- (void)frkRenderSources {
    NSArray *all = [FRKMediaCenter sessions];
    _sources.hidden = all.count < 2;
    if (_sources.hidden) return;
    NSMutableAttributedString *line = [[NSMutableAttributedString alloc] init];
    for (FRKMediaSession *s in all) {
        if (line.length) [line appendAttributedString:[[NSAttributedString alloc] initWithString:@"      "]];
        BOOL here = [s.identifier isEqualToString:_frkSource];
        NSString *text = [self frkNameOf:s among:all];
        if (!s.active) text = [text stringByAppendingString:@" (paused)"];
        [line appendAttributedString:[[NSAttributedString alloc] initWithString:text attributes:
            @{NSForegroundColorAttributeName: here ? FRKColorText : FRKColorDim, NSFontAttributeName: here ? FRKBoldFont(17) : FRKFont(17)}]];
    }
    _sources.attributedText = line;
}

- (NSString *)frkNameOf:(FRKMediaSession *)session among:(NSArray *)all {
    for (FRKMediaSession *o in all)         // one app with both music and a video
        if (o != session && ![o.identifier isEqualToString:session.identifier] && [o.name isEqualToString:session.name])
            return [session.name stringByAppendingString:session.status.video ? @" Video" : @" Music"];
    return session.name;
}

- (NSString *)frkDefaultHint:(FRKMediaSession *)s {
    NSMutableArray *h = [NSMutableArray array];
    if ([s can:FRKMediaPause] || [s can:FRKMediaPlay]) [h addObject:s.active ? @"Select: Pause" : @"Select: Play"];
    BOOL seek = [s can:FRKMediaSeek];
    if ([s can:FRKMediaNext]) [h addObject:seek ? @"◀︎ ▶︎ Previous / Next (hold to seek)" : @"◀︎ ▶︎ Previous / Next"];
    else if (seek) [h addObject:@"Hold ◀︎ ▶︎: Seek"];
    if ([s can:FRKMediaSetVolume]) [h addObjectsFromArray:@[@"▲ ▼ Volume", @"Hold Play/Pause: Options"]];
    else [h addObject:@"▼︎ Queue & Options"];
    [h addObject:@"Menu: Back"];
    return [h componentsJoinedByString:@"      "];
}

- (void)frkUpdateProgress {
    FRKMediaSession *s = [FRKMediaCenter session:_frkSource];
    if (s && s.status.state != FRKMediaStopped && !_content.hidden) [self frkShowProgress:s];
    else if (!_content.hidden || [FRKMediaCenter current]) [self frkRender];      // it ended without saying so
}

- (void)frkShowProgress:(FRKMediaSession *)s {
    FRKMediaStatus *st = s.status;
    _placeholder.hidden = _art.image != nil;          // URL artwork arrives later
    double dur = st.duration, pos = _holdSeeking ? _seekTarget : st.position;
    BOOL known = pos >= 0;
    _barBack.hidden = _barFill.hidden = !(known && dur > 0);
    CGRect b = _barBack.frame;
    _barFill.frame = CGRectMake(b.origin.x, b.origin.y, dur > 0 ? b.size.width * MAX(0, MIN(1, pos / dur)) : 0, b.size.height);
    _elapsed.text = known ? FRKClockString(pos) : @"";
    _remaining.text = known && dur > 0 ? [@"-" stringByAppendingString:FRKClockString(MAX(0, dur - pos))] : @"";
    NSMutableArray *line = [NSMutableArray array];
    if (st.count > 0) [line addObject:[NSString stringWithFormat:@"%ld of %ld", (long)st.index + 1, (long)st.count]];
    if (_holdSeeking) [line addObject:@"Seeking"];
    else if (st.state == FRKMediaLoading) [line addObject:@"Loading…"];
    else if (st.state == FRKMediaPaused) [line addObject:@"Paused"];
    else if (!st.count) [line addObject:@"Playing"];
    if (st.shuffle) [line addObject:@"Shuffle"];
    if (st.repeat == FRKRepeatAll) [line addObject:@"Repeat"];
    if (st.repeat == FRKRepeatOne) [line addObject:@"Repeat One"];
    _status.text = [line componentsJoinedByString:@"   ·   "];
}

// ---- remote ----
- (BOOL)frkWantsRepeat:(FRKKey)key {
    if (key == FRKKeyLeft || key == FRKKeyRight) return YES;
    return (key == FRKKeyUp || key == FRKKeyDown) && [[FRKMediaCenter session:_frkSource] can:FRKMediaSetVolume];
}

- (void)frkSend:(FRKMediaCommand)command to:(FRKMediaSession *)s value:(double)value {
    if (![s send:command value:value]) [self frkSay:[NSString stringWithFormat:@"%@ doesn't offer that here.", s.name]];
}

- (void)frkChangeVolume:(NSInteger)delta of:(FRKMediaSession *)s {
    NSInteger v = MAX(0, MIN(100, s.status.volume + delta));
    if (s.status.muted && delta > 0) [s send:FRKMediaSetMuted value:0];
    [s send:FRKMediaSetVolume value:v];
    [self frkSay:[NSString stringWithFormat:@"Volume %ld%%", (long)v]];
    [self frkRender];
}

- (BOOL)frkKey:(FRKKey)key repeat:(BOOL)isRepeat {
    if ([_custom respondsToSelector:_cmd] && [(FRKNowPlayingView *)_custom frkKey:key repeat:isRepeat]) return YES;
    FRKMediaSession *s = [FRKMediaCenter session:_frkSource];
    if (!s || s.status.state == FRKMediaStopped) return NO;
    BOOL volume = [s can:FRKMediaSetVolume];
    switch (key) {
        case FRKKeySelect: case FRKKeyPlayPause:
            [self frkSend:s.active ? FRKMediaPause : FRKMediaPlay to:s value:0];
            [self frkRender];
            return YES;
        case FRKKeyLeft: case FRKKeyRight: {
            if (!isRepeat) { _held = key; _holdSeeking = NO; _seekStreak = 0; return YES; }
            if (key != _held || ![s can:FRKMediaSeek] || s.status.position < 0) return YES;
            if (!_holdSeeking) { _holdSeeking = YES; _seekTarget = s.status.position; }
            _seekStreak++;
            double step = _seekStreak > 40 ? 10 : _seekStreak > 15 ? 5 : 2, dur = s.status.duration;
            _seekTarget = MAX(0, _seekTarget + (key == FRKKeyLeft ? -step : step));
            if (dur > 0) _seekTarget = MIN(MAX(0, dur - 1), _seekTarget);
            [self frkShowProgress:s];
            return YES;
        }
        case FRKKeyFwd: [self frkSend:FRKMediaNext to:s value:0]; return YES;
        case FRKKeyRew: [self frkSend:FRKMediaPrevious to:s value:0]; return YES;
        case FRKKeyUp: if (volume) [self frkChangeVolume:5 of:s]; return YES;
        case FRKKeyDown: if (volume) [self frkChangeVolume:-5 of:s]; return volume;
        default: return NO;
    }
}

- (void)frkKeyUp:(FRKKey)key {
    if ([_custom respondsToSelector:_cmd]) [(FRKNowPlayingView *)_custom frkKeyUp:key];
    if (key != _held || (key != FRKKeyLeft && key != FRKKeyRight)) return;
    BOOL seeking = _holdSeeking, tap = !seeking && _seekStreak == 0;
    [self frkStopHold];
    FRKMediaSession *s = [FRKMediaCenter session:_frkSource];
    if (!s) return;
    if (seeking) [self frkSend:FRKMediaSeek to:s value:_seekTarget];
    else if (tap) [self frkSend:key == FRKKeyLeft ? FRKMediaPrevious : FRKMediaNext to:s value:0];
    [self frkUpdateProgress];
}

@end
