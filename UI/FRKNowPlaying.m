// FRKNowPlaying: a view of FRKAudioQueue.shared.

#import "FRKit.h"

@implementation FRKNowPlaying {
    NSArray *_items;
    NSInteger _start;
    BOOL _shuffle;
    UIImageView *_backdrop, *_art;
    UILabel *_title, *_artist, *_album, *_status, *_elapsed, *_remaining, *_next, *_hint;
    UIView *_barBack, *_barFill;
    NSTimer *_timer;
    id _shownItem;
    NSString *_shownError;
    BOOL _hadTrack;
    // Left/Right: a tap changes song, holding seeks.
    FRKKey _held;
    BOOL _holdSeeking;
    double _seekTarget;
    int _seekStreak;
}

- (instancetype)initWithItems:(NSArray *)items index:(NSInteger)index shuffle:(BOOL)shuffle {
    if ((self = [super init])) { _items = items; _start = index; _shuffle = shuffle; }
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
    dim.backgroundColor = [FRKColorBG colorWithAlphaComponent:0.86];
    [self.frkRoot addSubview:dim];

    CGFloat as = FRKP(420), ax = FRKP(100), ay = floor((s.height - as) / 2) - FRKP(20);
    _art = [[UIImageView alloc] initWithFrame:CGRectMake(ax, ay, as, as)];
    _art.contentMode = UIViewContentModeScaleAspectFill;
    _art.clipsToBounds = YES;
    _art.backgroundColor = FRKColorCard;
    _art.layer.cornerRadius = FRKP(6);
    [self.frkRoot addSubview:_art];

    CGFloat x = ax + as + FRKP(60), w = s.width - x - FRKP(90);
    _status = FRKLabel(FRKFont(17), FRKColorDim, 1);
    _status.frame = CGRectMake(x, ay + FRKP(10), w, FRKP(24));
    [self.frkRoot addSubview:_status];
    _title = FRKLabel(FRKLightFont(40), FRKColorText, 2);
    [self.frkRoot addSubview:_title];
    _artist = FRKLabel(FRKFont(24), t.secondary, 1);
    [self.frkRoot addSubview:_artist];
    _album = FRKLabel(FRKFont(20), FRKColorDim, 1);
    [self.frkRoot addSubview:_album];

    CGFloat by = ay + as - FRKP(70);
    _barBack = [[UIView alloc] initWithFrame:CGRectMake(x, by, w, FRKP(6))];
    _barBack.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.25];
    _barBack.layer.cornerRadius = FRKP(3);
    [self.frkRoot addSubview:_barBack];
    _barFill = [[UIView alloc] initWithFrame:CGRectMake(x, by, 0, FRKP(6))];
    _barFill.backgroundColor = t.bar;
    _barFill.layer.cornerRadius = FRKP(3);
    [self.frkRoot addSubview:_barFill];
    _elapsed = FRKLabel(FRKFont(18), FRKColorText, 1);
    _elapsed.frame = CGRectMake(x, by + FRKP(16), FRKP(200), FRKP(24));
    [self.frkRoot addSubview:_elapsed];
    _remaining = FRKLabel(FRKFont(18), FRKColorText, 1);
    _remaining.textAlignment = NSTextAlignmentRight;
    _remaining.frame = CGRectMake(x + w - FRKP(200), by + FRKP(16), FRKP(200), FRKP(24));
    [self.frkRoot addSubview:_remaining];
    _next = FRKLabel(FRKFont(18), FRKColorDim, 1);
    _next.frame = CGRectMake(x, ay + as + FRKP(4), w, FRKP(24));
    [self.frkRoot addSubview:_next];

    _hint = FRKLabel(FRKFont(15), FRKColorDim, 1);
    _hint.textAlignment = NSTextAlignmentCenter;
    _hint.text = _frkHint ?: @"Select: Pause      ◀︎ ▶︎ Previous / Next (hold to seek)      ▼︎ Queue & Options      Menu: Back";
    _hint.frame = CGRectMake(FRKP(60), s.height - FRKP(50), s.width - FRKP(120), FRKP(20));
    [self.frkRoot addSubview:_hint];
}

- (void)setFrkHint:(NSString *)hint { _frkHint = [hint copy]; if (_hint && hint) _hint.text = hint; }

- (void)frkAppear:(BOOL)first {
    if (first && _items.count) {
        [[FRKAudioQueue shared] play:_items index:_start shuffle:_shuffle];
        _items = nil;
    }
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(frkRender) name:FRKAudioQueueChanged object:nil];
    [_timer invalidate];
    _timer = [NSTimer scheduledTimerWithTimeInterval:0.5 target:self selector:@selector(frkUpdateProgress) userInfo:nil repeats:YES];
    [self frkRender];
    [super frkAppear:first];
}

- (void)frkDisappear:(BOOL)final {
    [[NSNotificationCenter defaultCenter] removeObserver:self name:FRKAudioQueueChanged object:nil];
    [_timer invalidate]; _timer = nil;
    _held = FRKKeyNone; _holdSeeking = NO;
    [super frkDisappear:final];
}

- (void)dealloc { [_timer invalidate]; }

- (NSString *)frkLine:(FRKMediaInfo *)info {
    return info.artist.length ? [NSString stringWithFormat:@"%@  —  %@", info.title ?: @"", info.artist] : (info.title ?: @"");
}

- (void)frkRender {
    FRKAudioQueue *q = [FRKAudioQueue shared];
    id cur = q.current;
    NSArray *views = @[_art, _title, _artist, _album, _status, _barBack, _barFill, _elapsed, _remaining, _next, _hint];
    if (!cur) {
        // The queue ran out or was stopped: go back, unless there's an error to read.
        if (_hadTrack && !q.error.length && [self frkAlive] && [[self stack] peekController] == self) {
            __weak FRKNowPlaying *me = self;
            dispatch_async(dispatch_get_main_queue(), ^{ FRKNowPlaying *np = me; if ([np frkAlive] && ![FRKAudioQueue shared].current) [np frkPop]; });
            return;
        }
        for (UIView *v in views) v.hidden = YES;
        [self frkNotice:q.error.length ? [NSString stringWithFormat:@"Playback stopped.\n%@\n\nPress Menu to go back.", q.error]
                                       : @"Nothing is playing."];
        return;
    }
    _hadTrack = YES;
    [self frkNotice:nil];
    for (UIView *v in views) v.hidden = NO;

    if (cur != _shownItem) {
        _shownItem = cur;
        _holdSeeking = NO;
        FRKMediaInfo *info = [q infoFor:cur];
        [FRKImages load:info.artURL into:_art];
        [FRKImages load:info.backdropURL ?: info.artURL into:_backdrop];
        CGFloat x = _status.frame.origin.x, w = _status.frame.size.width, y = CGRectGetMaxY(_status.frame) + FRKP(12);
        _title.text = info.title;
        CGFloat th = [_title sizeThatFits:CGSizeMake(w, FRKP(110))].height;
        _title.frame = CGRectMake(x, y, w, th); y += th + FRKP(10);
        _artist.text = info.artist;
        _artist.frame = CGRectMake(x, y, w, FRKP(30)); y += FRKP(36);
        NSString *album = info.album ?: @"";
        if (album.length && info.detail.length) album = [album stringByAppendingFormat:@"  ·  %@", info.detail];
        _album.text = album;
        _album.frame = CGRectMake(x, y, w, FRKP(26));
    }
    id up = [q upNext];
    _next.text = up ? [@"Up next:  " stringByAppendingString:[self frkLine:[q infoFor:up]]] : @"";
    if (q.error.length && ![q.error isEqualToString:_shownError])
        [self frkToast:[@"Skipped a song that wouldn't play: " stringByAppendingString:q.error]];
    _shownError = q.error;
    [self frkUpdateProgress];
}

- (void)frkUpdateProgress {
    FRKAudioQueue *q = [FRKAudioQueue shared];
    if (!q.current) return;
    double dur = q.duration, pos = _holdSeeking ? _seekTarget : q.position;
    double frac = dur > 0 ? MAX(0, MIN(1, pos / dur)) : 0;
    CGRect b = _barBack.frame;
    _barFill.frame = CGRectMake(b.origin.x, b.origin.y, b.size.width * frac, b.size.height);
    _elapsed.text = FRKClockString(pos);
    _remaining.text = dur > 0 ? [@"-" stringByAppendingString:FRKClockString(MAX(0, dur - pos))] : @"";
    NSMutableArray *st = [NSMutableArray array];
    [st addObject:[NSString stringWithFormat:@"%ld of %lu", (long)q.index + 1, (unsigned long)q.queue.count]];
    if (_holdSeeking) [st addObject:@"Seeking"];
    else if (q.loading) [st addObject:@"Loading…"];
    else if (q.paused) [st addObject:@"Paused"];
    if (q.shuffle) [st addObject:@"Shuffle"];
    if (q.repeat == FRKRepeatAll) [st addObject:@"Repeat"];
    if (q.repeat == FRKRepeatOne) [st addObject:@"Repeat One"];
    _status.text = [st componentsJoinedByString:@"   ·   "];
}

- (void)frkShowQueue {
    __weak FRKNowPlaying *me = self;
    FRKMenu *menu = [FRKMenu menuWithTitle:@"Queue" items:nil];
    void (^back)(void) = ^{ FRKNowPlaying *np = me; if (np) [[np stack] popToController:np]; };
    menu.frkItemsBlock = ^NSArray *{
        FRKAudioQueue *q = [FRKAudioQueue shared];
        FRKNowPlaying *np = me;
        NSMutableArray *items = [NSMutableArray array];
        [items addObject:[FRKMenuItem title:@"Shuffle" value:q.shuffle ? @"On" : @"Off" action:^{ q.shuffle = !q.shuffle; }]];
        NSString *rep = q.repeat == FRKRepeatAll ? @"All" : q.repeat == FRKRepeatOne ? @"One" : @"Off";
        [items addObject:[FRKMenuItem title:@"Repeat" value:rep action:^{ q.repeat = (q.repeat + 1) % 3; }]];
        [items addObject:[FRKMenuItem title:@"Stop Playback" value:@"" action:^{
            back();
            dispatch_async(dispatch_get_main_queue(), ^{ [q stop]; });
        }]];
        NSArray *list = q.queue;
        for (NSUInteger i = 0; i < list.count; i++)
            [items addObject:[FRKMenuItem title:[np frkLine:[q infoFor:list[i]]] value:(NSInteger)i == q.index ? @"♪" : @""
                                         action:^{ back(); [q jumpTo:i]; }]];
        return items;
    };
    menu.frkFocus = 3 + [FRKAudioQueue shared].index;    // start on the current song
    [self frkPush:menu];
}

- (BOOL)frkWantsRepeat:(FRKKey)key { return key == FRKKeyLeft || key == FRKKeyRight; }

- (BOOL)frkKey:(FRKKey)key repeat:(BOOL)isRepeat {
    if ([super frkKey:key repeat:isRepeat]) return YES;
    FRKAudioQueue *q = [FRKAudioQueue shared];
    if (!q.current) return NO;                   // Menu pops
    switch (key) {
        case FRKKeySelect: case FRKKeyPlayPause: [q togglePause]; [self frkUpdateProgress]; return YES;
        case FRKKeyLeft: case FRKKeyRight: {
            if (!isRepeat) { _held = key; _holdSeeking = NO; _seekStreak = 0; return YES; }
            if (key != _held || q.duration <= 0 || q.loading) return YES;
            if (!_holdSeeking) { _holdSeeking = YES; _seekTarget = q.position; }
            _seekStreak++;
            double step = _seekStreak > 40 ? 10 : _seekStreak > 15 ? 5 : 2;
            _seekTarget = MAX(0, MIN(q.duration - 1, _seekTarget + (key == FRKKeyLeft ? -step : step)));
            [self frkUpdateProgress];
            return YES;
        }
        case FRKKeyFwd: [q next]; return YES;
        case FRKKeyRew: [q previous]; return YES;
        case FRKKeyDown: case FRKKeySelectHold: [self frkShowQueue]; return YES;
        case FRKKeyUp: return YES;
        default: return NO;
    }
}

- (void)frkKeyUp:(FRKKey)key {
    [super frkKeyUp:key];
    if (key != _held || (key != FRKKeyLeft && key != FRKKeyRight)) return;
    _held = FRKKeyNone;
    FRKAudioQueue *q = [FRKAudioQueue shared];
    if (_holdSeeking) { [q seekTo:_seekTarget]; _holdSeeking = NO; }
    else if (key == FRKKeyLeft) [q previous];
    else [q next];
    [self frkUpdateProgress];
}

@end
