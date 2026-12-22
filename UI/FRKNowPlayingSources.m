// FRKNowPlayingSources: every source of FRKMediaCenter at once.

#import "FRKit.h"

#define FRK_VISIBLE_BARS 3

@implementation FRKNowPlayingSources {
    NSArray *_sessions, *_bars;
    FRKRows *_rows;
    UILabel *_more;
    NSString *_focused;             // the source with focus; nil: the rows below have it
    NSInteger _first;               // source in the topmost bar
    NSTimer *_timer;
}

- (void)frkBuild {
    [super frkBuild];
    CGSize s = self.frkRoot.bounds.size;
    CGFloat x = FRKP(120), w = s.width - 2 * x, y = FRKP(104);
    UILabel *title = FRKLabel(FRKLightFont(34), FRKColorText, 1);
    title.text = @"Playing on This Apple TV";
    title.frame = CGRectMake(x, FRKP(44), w, FRKP(44));
    [self.frkRoot addSubview:title];
    _more = FRKLabel(FRKFont(17), FRKColorDim, 1);
    _more.textAlignment = NSTextAlignmentRight;
    _more.frame = CGRectMake(x, FRKP(58), w, FRKP(24));
    [self.frkRoot addSubview:_more];
    NSMutableArray *bars = [NSMutableArray array];
    for (int i = 0; i < FRK_VISIBLE_BARS; i++) {
        FRKNowBar *bar = [[FRKNowBar alloc] initWithFrame:CGRectMake(x, y, w, [FRKNowBar frkHeight])];
        [self.frkRoot addSubview:bar];
        [bars addObject:bar];
        y += [FRKNowBar frkHeight] + FRKP(16);
    }
    _bars = bars;
    _rows = [[FRKRows alloc] initWithFrame:CGRectMake(x, y + FRKP(4), w, FRKP(112))];
    [self.frkRoot addSubview:_rows];
    UILabel *hint = FRKLabel(FRKFont(15), FRKColorDim, 1);
    hint.textAlignment = NSTextAlignmentCenter;
    hint.text = @"With several at once off, starting one source pauses the others.      Hold Play/Pause: Open the app      Menu: Back";
    hint.frame = CGRectMake(FRKP(60), s.height - FRKP(50), s.width - FRKP(120), FRKP(20));
    [self.frkRoot addSubview:hint];
}

- (void)frkAppear:(BOOL)first {
    if (first) _focused = [FRKMediaCenter current].identifier;
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(frkRefresh) name:FRKMediaChanged object:nil];
    [_timer invalidate];
    _timer = [NSTimer scheduledTimerWithTimeInterval:1 target:self selector:@selector(frkRefresh) userInfo:nil repeats:YES];
    [self frkRefresh];
    [super frkAppear:first];
}

- (void)frkDisappear:(BOOL)final {
    [[NSNotificationCenter defaultCenter] removeObserver:self name:FRKMediaChanged object:nil];
    [_timer invalidate]; _timer = nil;
    [super frkDisappear:final];
}

- (void)dealloc { [_timer invalidate]; }

- (NSInteger)frkFocusedIndex {
    for (NSUInteger i = 0; i < _sessions.count; i++) if ([[_sessions[i] identifier] isEqualToString:_focused]) return i;
    return NSNotFound;
}

- (void)frkRefresh {
    NSInteger old = [self frkFocusedIndex];
    _sessions = [FRKMediaCenter sessions];
    NSInteger count = _sessions.count, i = [self frkFocusedIndex];
    if (_focused && i == NSNotFound) {      // the focused one ended: its neighbour, or the rows
        i = old == NSNotFound ? 0 : MIN(old, count - 1);
        _focused = count ? [_sessions[i] identifier] : nil;
    }
    if (_focused) _first = MAX(i - FRK_VISIBLE_BARS + 1, MIN(_first, i));
    _first = MAX(0, MIN(_first, count - FRK_VISIBLE_BARS));
    for (NSInteger b = 0; b < FRK_VISIBLE_BARS; b++) {
        FRKNowBar *bar = _bars[b];
        FRKMediaSession *s = _first + b < count ? _sessions[_first + b] : nil;
        bar.hidden = s == nil;
        if (!s) continue;
        [bar frkShowSession:s named:YES];
        bar.frkLit = [s.identifier isEqualToString:_focused];
    }
    _more.text = count > FRK_VISIBLE_BARS ? [NSString stringWithFormat:@"%ld–%ld of %ld", (long)_first + 1, (long)_first + FRK_VISIBLE_BARS, (long)count] : @"";
    [self frkNotice:count ? nil : @"Nothing is playing."];

    NSArray *rows = @[
        [FRKListItem key:@"several" title:@"Play Several Sources at Once" value:FRKMediaCenter.allowsSeveral ? @"On" : @"Off"
                  action:^{ FRKMediaCenter.allowsSeveral = !FRKMediaCenter.allowsSeveral; }],
        [FRKListItem key:@"pause" title:@"Pause All" value:@"" action:^{ [FRKMediaCenter pauseAllExcept:nil]; }],
    ];
    for (FRKListItem *row in rows) row.inert = _focused != nil;     // no highlight while a source has focus
    _rows.frkItems = rows;
}

- (void)frkFocusSource:(NSInteger)index {
    _focused = [_sessions[index] identifier];
    [self frkRefresh];
}

- (BOOL)frkWantsHold:(FRKKey)key { return key == FRKKeyPlayPause; }
- (BOOL)frkWantsRepeat:(FRKKey)key { return key == FRKKeyUp || key == FRKKeyDown; }

- (BOOL)frkKey:(FRKKey)key repeat:(BOOL)isRepeat {
    if ([super frkKey:key repeat:isRepeat]) return YES;
    NSInteger i = [self frkFocusedIndex], count = _sessions.count;
    if (key == FRKKeyMenu) return NO;
    if (!_focused || i == NSNotFound) {
        if (key == FRKKeyDown) [_rows frkMove:1];
        else if (key == FRKKeyUp && ![_rows frkMove:-1] && count) [self frkFocusSource:count - 1];
        else if (key == FRKKeySelect && _rows.frkFocusedItem.action) { _rows.frkFocusedItem.action(); [self frkRefresh]; }
        return YES;
    }
    switch (key) {
        case FRKKeyUp: if (i > 0) [self frkFocusSource:i - 1]; return YES;
        case FRKKeyDown:
            if (i + 1 < count) [self frkFocusSource:i + 1];
            else { _focused = nil; [self frkRefresh]; }
            return YES;
        case FRKKeySelect:
            if (_frkOnChoose) _frkOnChoose(_focused);
            else [self frkPush:[[FRKNowPlaying alloc] initWithSource:_focused]];
            return YES;
        case FRKKeyPlayPauseHold: [_sessions[i] openApp]; return YES;
        default: [_bars[i - _first] frkAudioKey:key repeat:isRepeat]; return YES;
    }
}

@end
