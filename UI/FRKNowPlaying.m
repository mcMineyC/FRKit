// FRKNowPlaying: a view of one FRKMediaCenter source.

#import "FRKit.h"

@implementation FRKNowPlaying {
    NSArray *_items;
    NSInteger _start;
    BOOL _shuffle, _preferQueue;
    UIView *_tint, *_dim, *_content, *_barBack, *_barFill;
    UIImageView *_backdrop, *_art;
    UILabel *_title, *_artist, *_album, *_status, *_elapsed, *_remaining, *_footer, *_hint, *_placeholder, *_sources;
    CGRect _artFrame;
    NSTimer *_timer;
    NSString *_shownText, *_shownError;
    id _shownArt;                   // the NSURL or NSData in _art
    BOOL _hadTrack;
    // Left/Right: a tap changes track, holding seeks.
    FRKKey _held;
    BOOL _holdSeeking;
    double _seekTarget;
    int _seekStreak;
}

- (id)init {
    if ((self = [super init])) _frkClosesWhenDone = YES;
    return self;
}

- (instancetype)initWithSource:(NSString *)identifier {
    if ((self = [self init])) _frkSource = [identifier copy];
    return self;
}

- (instancetype)initWithItems:(NSArray *)items index:(NSInteger)index shuffle:(BOOL)shuffle {
    if ((self = [self init])) { _items = items; _start = index; _shuffle = shuffle; _preferQueue = YES; }
    return self;
}

+ (void)frkPresentSource:(NSString *)identifier {
    BRControllerStack *stack = FRKApplicationStack();
    id top = [stack peekController];
    // By selector, not class: the screen in front may be another app's copy of this one.
    if ([top respondsToSelector:@selector(frkShowSource:)]) { [top frkShowSource:identifier]; return; }
    for (id c in [[stack controllers] copy]) if ([c isKindOfClass:[FRKNowPlaying class]]) [stack removeController:c];
    FRKLog(@"now playing: showing %@ over %@", identifier, [top class]);
    [stack pushController:[[self alloc] initWithSource:identifier]];
}

// ---- view ----
- (void)frkBuild {
    [super frkBuild];
    CGRect full = self.frkRoot.bounds;
    CGSize s = full.size;
    FRKTheme *t = [FRKTheme shared];
    _tint = [[UIView alloc] initWithFrame:full];
    [self.frkRoot addSubview:_tint];
    _backdrop = [[UIImageView alloc] initWithFrame:CGRectInset(full, -FRKP(60), -FRKP(60))];
    _backdrop.contentMode = UIViewContentModeScaleAspectFill;
    _backdrop.layer.magnificationFilter = kCAFilterTrilinear;
    [self.frkRoot addSubview:_backdrop];
    _dim = [[UIView alloc] initWithFrame:full];
    [self.frkRoot addSubview:_dim];
    _content = [[UIView alloc] initWithFrame:full];
    [self.frkRoot addSubview:_content];

    CGFloat as = FRKP(420), ax = FRKP(100), ay = floor((s.height - as) / 2) - FRKP(20);
    _artFrame = CGRectMake(ax, ay, as, as);
    _art = [[UIImageView alloc] initWithFrame:_artFrame];
    _art.contentMode = UIViewContentModeScaleAspectFill;
    _art.clipsToBounds = YES;
    _art.backgroundColor = FRKColorCard;
    _art.layer.cornerRadius = FRKP(6);
    _placeholder = FRKLabel(FRKLightFont(120), [FRKColorDim colorWithAlphaComponent:0.5], 1);
    _placeholder.text = @"♪";
    _placeholder.textAlignment = NSTextAlignmentCenter;
    [_content addSubview:_art];
    [_art addSubview:_placeholder];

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
    _barBack = [[UIView alloc] initWithFrame:CGRectMake(x, by, w, FRKP(6))];
    _barBack.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.25];
    _barBack.layer.cornerRadius = FRKP(3);
    [_content addSubview:_barBack];
    _barFill = [[UIView alloc] initWithFrame:CGRectMake(x, by, 0, FRKP(6))];
    _barFill.layer.cornerRadius = FRKP(3);
    [_content addSubview:_barFill];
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
    [self.frkRoot addSubview:_hint];
}

- (void)setFrkHint:(NSString *)hint { _frkHint = [hint copy]; if (_hint) [self frkRender]; }

- (void)frkAppear:(BOOL)first {
    if (first && _items.count) [[FRKAudioQueue shared] play:_items index:_start shuffle:_shuffle];
    _items = nil;
    if (first && _preferQueue && ([FRKAudioQueue shared].current || [FRKAudioQueue shared].error.length))
        _frkSource = [FRKAudioQueue shared].sourceIdentifier;
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(frkRender) name:FRKMediaChanged object:nil];
    [_timer invalidate];
    _timer = [NSTimer scheduledTimerWithTimeInterval:0.5 target:self selector:@selector(frkUpdateProgress) userInfo:nil repeats:YES];
    [self frkRender];
    [super frkAppear:first];
}

- (void)frkDisappear:(BOOL)final {
    [[NSNotificationCenter defaultCenter] removeObserver:self name:FRKMediaChanged object:nil];
    [_timer invalidate]; _timer = nil;
    [self frkStopHold];
    [super frkDisappear:final];
}

- (void)dealloc { [_timer invalidate]; }

- (void)frkStopHold { _held = FRKKeyNone; _holdSeeking = NO; }

- (void)frkShowSource:(NSString *)identifier {
    if (identifier && [identifier isEqualToString:_frkSource]) return;
    _frkSource = [identifier copy];
    _hadTrack = NO;
    _shownError = nil;
    [self frkStopHold];
    if (_title) [self frkRender];
}

// The session on screen. Moves on to another source when there's no reason to stay with this one.
- (FRKMediaSession *)frkSession {
    FRKMediaSession *s = [FRKMediaCenter session:_frkSource];
    if (s && (s.status.state != FRKMediaStopped || s.status.error.length)) return s;
    FRKMediaSession *other = [FRKMediaCenter current];
    if (!other || (_hadTrack && !other.active)) return nil;
    [self frkStopHold];
    _hadTrack = NO;
    _shownError = nil;
    _frkSource = other.identifier;
    return other;
}

- (void)frkRender {
    FRKMediaSession *s = [self frkSession];
    FRKMediaStatus *st = s.status;
    if (!s || st.state == FRKMediaStopped) { [self frkRenderEmpty:st.error]; return; }
    _hadTrack = YES;
    [self frkNotice:nil];
    _content.hidden = NO;
    [self frkRenderArt:st];
    [self frkRenderText:st];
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

    if (st.error.length && ![st.error isEqualToString:_shownError])
        [self frkToast:[@"Skipped a song that wouldn't play: " stringByAppendingString:st.error]];
    _shownError = st.error;
    [self frkShowProgress:s];
}

- (void)frkRenderEmpty:(NSString *)error {
    // The source ended or was stopped: go back, unless there's an error to read.
    if (_hadTrack && !error.length && _frkClosesWhenDone && [self frkAlive] && [[self stack] peekController] == self) {
        __weak FRKNowPlaying *me = self;
        dispatch_async(dispatch_get_main_queue(), ^{ FRKNowPlaying *np = me; if ([np frkAlive] && ![np frkSession]) [np frkPop]; });
        return;
    }
    _content.hidden = YES;
    _backdrop.image = nil;
    _shownArt = nil;
    _tint.backgroundColor = FRKColorBG;
    _hint.text = _frkHint ?: @"Menu: Back";
    NSString *text = _frkEmptyText ? _frkEmptyText() : nil;
    [self frkNotice:error.length ? [NSString stringWithFormat:@"Playback stopped.\n%@\n\nPress Menu to go back.", error]
                                 : text ?: @"Nothing is playing."];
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
        [FRKImages load:info.backdropURL ?: info.artURL into:_backdrop];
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
    [FRKImages load:nil into:_backdrop];
    _art.alpha = 1;                         // a load that was fading in may have left it
    _placeholder.hidden = img != nil;
    _backdrop.alpha = 0.45;
    _dim.backgroundColor = [FRKColorBG colorWithAlphaComponent:0.55];
    [UIView transitionWithView:_art duration:0.4 options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{ self->_art.image = img; } completion:nil];
    [UIView transitionWithView:_backdrop duration:0.8 options:UIViewAnimationOptionTransitionCrossDissolve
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
    CGFloat x = _status.frame.origin.x, w = _status.frame.size.width, y = CGRectGetMaxY(_status.frame) + FRKP(12);
    _title.text = info.title.length ? info.title : @"Unknown title";
    CGFloat th = [_title sizeThatFits:CGSizeMake(w, FRKP(110))].height;
    _title.frame = CGRectMake(x, y, w, th); y += th + FRKP(10);
    _artist.text = info.artist;
    _artist.frame = CGRectMake(x, y, w, FRKP(30)); y += info.artist.length ? FRKP(36) : 0;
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
    if ([s can:FRKMediaSetVolume]) [h addObjectsFromArray:@[@"▲ ▼ Volume", @"Hold Select: Options"]];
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

// ---- options ----
- (void)frkShowQueue {
    __weak FRKNowPlaying *me = self;
    NSString *source = _frkSource;
    FRKMenu *menu = [FRKMenu menuWithTitle:@"Now Playing" items:nil];
    __weak FRKMenu *wm = menu;
    void (^back)(void) = ^{ FRKNowPlaying *np = me; if (np) [[np stack] popToController:np]; };
    menu.frkItemsBlock = ^NSArray *{
        FRKMediaSession *s = [FRKMediaCenter session:source];
        BOOL (^send)(FRKMediaCommand, double) = ^BOOL(FRKMediaCommand c, double v) { return [[FRKMediaCenter session:source] send:c value:v]; };
        NSMutableArray *items = [NSMutableArray array];
        NSUInteger n = [FRKMediaCenter sessions].count;
        [items addObject:[FRKMenuItem title:@"Sources" value:n == 1 ? @"1 source" : [NSString stringWithFormat:@"%lu sources", (unsigned long)n]
                                     action:^{
            FRKNowPlayingSources *list = [[FRKNowPlayingSources alloc] init];
            list.frkOnChoose = ^(NSString *identifier) { [me frkShowSource:identifier]; back(); };
            [wm frkPush:list];
        }]];
        if ([s can:FRKMediaSetShuffle])
            [items addObject:[FRKMenuItem title:@"Shuffle" value:s.status.shuffle ? @"On" : @"Off"
                                         action:^{ send(FRKMediaSetShuffle, !s.status.shuffle); }]];
        if ([s can:FRKMediaSetRepeat]) {
            FRKRepeat r = s.status.repeat;
            [items addObject:[FRKMenuItem title:@"Repeat" value:r == FRKRepeatAll ? @"All" : r == FRKRepeatOne ? @"One" : @"Off"
                                         action:^{ send(FRKMediaSetRepeat, (r + 1) % 3); }]];
        }
        if ([s can:FRKMediaStop])
            [items addObject:[FRKMenuItem title:@"Stop Playback" value:@"" action:^{
                back();
                dispatch_async(dispatch_get_main_queue(), ^{ send(FRKMediaStop, 0); });
            }]];
        FRKNowPlaying *np = me;
        NSArray *queue = [s can:FRKMediaJumpTo] ? s.queue : nil;
        // Start on the current song.
        if (queue.count && !wm.frkList.frkItems.count && np) wm.frkFocus = (NSInteger)items.count + s.status.index;
        [queue enumerateObjectsUsingBlock:^(NSString *line, NSUInteger i, BOOL *stop) {
            [items addObject:[FRKMenuItem title:line value:(NSInteger)i == s.status.index ? @"♪" : @""
                                         action:^{ back(); send(FRKMediaJumpTo, i); }]];
        }];
        return items;
    };
    [self frkPush:menu];
}

// ---- remote ----
- (BOOL)frkWantsRepeat:(FRKKey)key {
    if (key == FRKKeyLeft || key == FRKKeyRight) return YES;
    return (key == FRKKeyUp || key == FRKKeyDown) && [[FRKMediaCenter session:_frkSource] can:FRKMediaSetVolume];
}

- (void)frkSend:(FRKMediaCommand)command to:(FRKMediaSession *)s value:(double)value {
    if (![s send:command value:value]) [self frkToast:[NSString stringWithFormat:@"%@ doesn't offer that here.", s.name]];
}

- (void)frkChangeVolume:(NSInteger)delta of:(FRKMediaSession *)s {
    NSInteger v = MAX(0, MIN(100, s.status.volume + delta));
    if (s.status.muted && delta > 0) [s send:FRKMediaSetMuted value:0];
    [s send:FRKMediaSetVolume value:v];
    [self frkToast:[NSString stringWithFormat:@"Volume %ld%%", (long)v]];
    [self frkRender];
}

- (BOOL)frkKey:(FRKKey)key repeat:(BOOL)isRepeat {
    if ([super frkKey:key repeat:isRepeat]) return YES;
    FRKMediaSession *s = [FRKMediaCenter session:_frkSource];
    if (!s || s.status.state == FRKMediaStopped) return NO;      // Menu pops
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
        case FRKKeyDown: if (volume) [self frkChangeVolume:-5 of:s]; else [self frkShowQueue]; return YES;
        case FRKKeySelectHold: [self frkShowQueue]; return YES;
        default: return NO;
    }
}

- (void)frkKeyUp:(FRKKey)key {
    [super frkKeyUp:key];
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
