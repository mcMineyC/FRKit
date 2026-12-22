// FRKAudioQueue: the music engine. Lives outside any screen so music keeps playing while you browse.

#import "FRKit.h"
#import <AVFoundation/AVFoundation.h>

NSString *const FRKAudioQueueChanged = @"FRKAudioQueueChanged";
static void *kFRKAudioCtx = &kFRKAudioCtx;

@implementation FRKAudioQueue {
    NSArray *_original;              // the queue in its unshuffled order
    NSMutableArray *_queue;
    NSInteger _index, _attempt;
    BOOL _active, _paused, _started, _ended, _resolved, _retryable;
    AVPlayer *_player;
    AVPlayerItem *_playerItem;
    BOOL _observing;
    NSUInteger _gen, _failures;
    NSTimer *_tick;
    NSTimeInterval _lastReport, _lastActivity, _lastMoved;
    double _lastPos, _duration;
    BOOL _seekPending;
    double _seekTarget;
    FRKMediaSource *_source;
}

+ (FRKAudioQueue *)shared {
    static FRKAudioQueue *q; static dispatch_once_t once;
    dispatch_once(&once, ^{ q = [[FRKAudioQueue alloc] init]; });
    return q;
}

- (instancetype)init {
    if ((self = [super init])) _frkReportInterval = 10;
    return self;
}

- (NSArray *)queue { return [_queue copy] ?: @[]; }
- (NSInteger)index { return _index; }
- (BOOL)active { return _active; }
- (BOOL)paused { return _paused; }
- (double)duration { return _duration; }
- (id)current { return _active && _index >= 0 && _index < (NSInteger)_queue.count ? _queue[_index] : nil; }

- (BOOL)loading {
    if (!_active) return NO;
    if (!_started || _seekPending) return YES;
    return !_paused && _player.rate == 0 && !_playerItem.playbackLikelyToKeepUp;
}

- (double)position {
    if (_seekPending) return _seekTarget;
    if (!_player || !_started) return 0;
    double t = CMTimeGetSeconds(_player.currentTime);
    return isfinite(t) ? MAX(0, t) : 0;
}

- (FRKMediaInfo *)infoFor:(id)item {
    FRKMediaInfo *i = item && _frkDescriber ? _frkDescriber(item) : nil;
    if (!i) { i = [[FRKMediaInfo alloc] init]; i.title = item ? FRKString([item description]) : @""; }
    return i;
}

- (id)upNext {
    NSArray *q = _queue;
    if (!self.current) return nil;
    if (_index + 1 < (NSInteger)q.count) return q[_index + 1];
    return _repeat == FRKRepeatAll && q.count > 1 ? q[0] : nil;
}

- (void)frkChanged {
    [[NSNotificationCenter defaultCenter] postNotificationName:FRKAudioQueueChanged object:self];
    [[self frkSource] frkChanged];
}

// ---- FRKMediaCenter ----
// Made on first use: the queue is usually configured before FRKRuntimeStart has set the app's name.
- (FRKMediaSource *)frkSource {
    if (_source) return _source;
    __weak FRKAudioQueue *me = self;
    _source = [[FRKMediaSource alloc] initWithKind:@"music"];
    _source.frkStatus = ^FRKMediaStatus *{ return [me frkMediaStatus]; };
    _source.frkCommand = ^(FRKMediaCommand command, double value) { [me frkMediaCommand:command value:value]; };
    _source.frkQueue = ^NSArray *{
        FRKAudioQueue *q = me;
        NSMutableArray *lines = [NSMutableArray array];
        for (id item in q.queue) [lines addObject:[q frkLineFor:item]];
        return lines;
    };
    return _source;
}

- (NSString *)sourceIdentifier { return [self frkSource].identifier; }

- (NSString *)frkLineFor:(id)item {
    FRKMediaInfo *i = [self infoFor:item];
    return i.artist.length ? [NSString stringWithFormat:@"%@  —  %@", i.title ?: @"", i.artist] : (i.title ?: @"");
}

- (FRKMediaStatus *)frkMediaStatus {
    id cur = self.current;
    if (!cur && !_error.length) return nil;
    FRKMediaStatus *s = [[FRKMediaStatus alloc] init];
    s.error = _error;
    if (!cur) return s;                     // stopped by an error: Now Playing says why
    s.info = [self infoFor:cur];
    s.state = _paused ? FRKMediaPaused : self.loading ? FRKMediaLoading : FRKMediaPlaying;
    s.position = self.position;
    s.duration = _duration;
    s.index = _index;
    s.count = _queue.count;
    s.shuffle = _shuffle;
    s.repeat = _repeat;
    id up = [self upNext];
    if (up) s.upNext = [self frkLineFor:up];
    s.commands = FRKMediaMask(FRKMediaPlay) | FRKMediaMask(FRKMediaPause) | FRKMediaMask(FRKMediaNext) | FRKMediaMask(FRKMediaPrevious) |
                 FRKMediaMask(FRKMediaStop) | FRKMediaMask(FRKMediaSetShuffle) | FRKMediaMask(FRKMediaSetRepeat) | FRKMediaMask(FRKMediaJumpTo);
    if (_started && _duration > 0) s.commands |= FRKMediaMask(FRKMediaSeek);
    return s;
}

- (void)frkMediaCommand:(FRKMediaCommand)command value:(double)value {
    switch (command) {
        case FRKMediaPlay: [self resume]; break;
        case FRKMediaPause: [self pause]; break;
        case FRKMediaNext: [self next]; break;
        case FRKMediaPrevious: [self previous]; break;
        case FRKMediaStop: [self stop]; break;
        case FRKMediaSeek: [self seekTo:value]; break;
        case FRKMediaSetShuffle: self.shuffle = value != 0; break;
        case FRKMediaSetRepeat: self.repeat = (FRKRepeat)value; break;
        case FRKMediaJumpTo: [self jumpTo:(NSInteger)value]; break;
        default: break;
    }
}

- (void)frkEvent:(FRKAudioEvent)event {
    if (event == FRKAudioProgress || event == FRKAudioStart) _lastReport = [NSDate timeIntervalSinceReferenceDate];
    id item = _index >= 0 && _index < (NSInteger)_queue.count ? _queue[_index] : nil;
    if (_frkOnEvent && item) _frkOnEvent(self, event, item);
}

// The song being left was resolved: tell the app it's over (records the play, stops any conversion).
- (void)frkLeaveTrack {
    if (!_resolved) return;
    _resolved = NO;
    [self frkEvent:FRKAudioStop];
}

// ---- queue ----
- (void)play:(NSArray *)items index:(NSInteger)index shuffle:(BOOL)shuffle {
    id first = index >= 0 && index < (NSInteger)items.count ? items[index] : nil;
    NSArray *list = _frkPrepare ? _frkPrepare(items ?: @[]) : items;
    if (!list.count) return;
    [self frkLeaveTrack];
    _error = nil;
    _original = [list copy];
    _queue = [list mutableCopy];
    NSUInteger start = first ? [_queue indexOfObjectIdenticalTo:first] : NSNotFound;
    _index = start == NSNotFound ? 0 : start;
    _shuffle = shuffle;
    if (shuffle) [self frkShuffleKeepingCurrent:first != nil && start != NSNotFound];
    _failures = 0;
    [self frkStartTrack];
}

- (void)frkShuffleKeepingCurrent:(BOOL)keep {
    id cur = keep && _index < (NSInteger)_queue.count ? _queue[_index] : nil;
    NSMutableArray *rest = [_original mutableCopy];
    if (cur) [rest removeObjectIdenticalTo:cur];
    for (NSUInteger i = rest.count; i > 1; i--)
        [rest exchangeObjectAtIndex:i - 1 withObjectAtIndex:arc4random_uniform((u_int32_t)i)];
    if (cur) [rest insertObject:cur atIndex:0];
    _queue = rest;
    _index = 0;
}

- (void)setShuffle:(BOOL)on {
    if (on == _shuffle) return;
    _shuffle = on;
    if (!_queue.count) return;
    if (on) [self frkShuffleKeepingCurrent:YES];
    else {
        id cur = _queue[_index];
        _queue = [_original mutableCopy];
        NSUInteger i = [_queue indexOfObjectIdenticalTo:cur];
        _index = i == NSNotFound ? 0 : i;
    }
    [self frkChanged];
}

- (void)setRepeat:(FRKRepeat)repeat { _repeat = repeat; [self frkChanged]; }

- (void)next {
    if (!_active) return;
    NSInteger to;
    if (_index + 1 < (NSInteger)_queue.count) to = _index + 1;
    else if (_repeat == FRKRepeatAll) to = 0;
    else return;
    [self frkLeaveTrack];      // reports the song we are leaving, so before _index changes
    _index = to;
    [self frkStartTrack];
}

- (void)previous {
    if (!_active) return;
    if (self.position > 3 || (_index == 0 && _repeat != FRKRepeatAll)) { [self seekTo:0]; return; }
    [self frkLeaveTrack];      // reports the song we are leaving, so before _index changes
    _index = _index > 0 ? _index - 1 : (NSInteger)_queue.count - 1;
    [self frkStartTrack];
}

- (void)jumpTo:(NSInteger)index {
    if (!_active || index < 0 || index >= (NSInteger)_queue.count) return;
    [self frkLeaveTrack];
    _index = index;
    [self frkStartTrack];
}

// What happens when a song finishes by itself.
- (void)frkAdvance {
    [self frkLeaveTrack];
    if (_repeat == FRKRepeatOne) { [self frkStartTrack]; return; }
    if (_index + 1 < (NSInteger)_queue.count) { _index++; [self frkStartTrack]; return; }
    if (_repeat == FRKRepeatAll) {
        if (_shuffle) [self frkShuffleKeepingCurrent:NO];
        _index = 0;
        [self frkStartTrack];
        return;
    }
    [self stop];
}

- (void)stop {
    if (!_active && !_player) return;
    _gen++;
    [self frkLeaveTrack];
    [self frkTeardown];
    _active = NO; _paused = NO; _started = NO; _seekPending = NO;
    _queue = nil; _original = nil; _index = 0;
    [_tick invalidate]; _tick = nil;
    FRKAudioSessionRelease(self.sourceIdentifier);
    FRKLog(@"audio queue stopped");
    [self frkChanged];
}

// ---- transport ----
- (void)togglePause {
    if (!_player || !_started) return;
    _paused = !_paused;
    if (_paused) [_player pause]; else [_player play];
    [self frkEvent:FRKAudioProgress];
    [self frkChanged];
}

- (void)pause { if (!_paused) [self frkSetPaused:YES]; }
- (void)resume { if (_paused) [self frkSetPaused:NO]; }

- (void)frkSetPaused:(BOOL)paused {
    if (!_active) return;
    if (_started) { [self togglePause]; return; }
    _paused = paused;                  // still loading: takes effect when the song is ready
    [self frkChanged];
}

- (void)seekTo:(double)seconds {
    if (!_player || !_started) return;
    double target = MAX(0, _duration > 0 ? MIN(seconds, _duration - 1) : seconds);
    _seekPending = YES; _seekTarget = target;
    NSUInteger gen = _gen;
    [_player seekToTime:CMTimeMakeWithSeconds(target, 600) completionHandler:^(BOOL finished) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (gen != self->_gen || self->_seekTarget != target) return;   // superseded
            self->_seekPending = NO;
            self->_lastMoved = [NSDate timeIntervalSinceReferenceDate];
            if (!self->_paused) [self->_player play];
            [self frkEvent:FRKAudioProgress];
        });
    }];
}

// ---- stream setup ----
- (void)frkStartTrack {
    _attempt = 0;
    _paused = NO;
    [self frkOpen];
}

- (void)frkOpen {
    NSUInteger gen = ++_gen;
    id item = _queue[_index];
    [self frkTeardown];
    if (!_active) FRKAudioSessionHold(self.sourceIdentifier);
    _active = YES; _started = NO; _ended = NO; _seekPending = NO; _error = nil; _resolved = NO;
    _duration = [self infoFor:item].duration;
    _lastPos = 0; _lastMoved = [NSDate timeIntervalSinceReferenceDate];
    if (!_tick) _tick = [NSTimer scheduledTimerWithTimeInterval:1 target:self selector:@selector(frkTick) userInfo:nil repeats:YES];
    [self frkChanged];

    if (!_frkResolver) { [self frkTrackFailed:@"No resolver is set on FRKAudioQueue."]; return; }
    _frkResolver(self, item, _attempt, ^(NSURL *url, NSString *error, BOOL retryable) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (gen != self->_gen) return;
            if (!url) { [self frkTrackFailed:error.length ? error : @"No stream for this song."]; return; }
            self->_resolved = YES;
            self->_retryable = retryable;
            [self frkStartURL:url];
        });
    });
}

- (void)frkStartURL:(NSURL *)url {
    _playerItem = [AVPlayerItem playerItemWithURL:url];
    [_playerItem addObserver:self forKeyPath:@"status" options:0 context:kFRKAudioCtx];
    _observing = YES;
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self selector:@selector(frkEnded:) name:AVPlayerItemDidPlayToEndTimeNotification object:_playerItem];
    [nc addObserver:self selector:@selector(frkItemFailed:) name:AVPlayerItemFailedToPlayToEndTimeNotification object:_playerItem];
    _player = [AVPlayer playerWithPlayerItem:_playerItem];
    _player.actionAtItemEnd = AVPlayerActionAtItemEndPause;
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context != kFRKAudioCtx) { [super observeValueForKeyPath:keyPath ofObject:object change:change context:context]; return; }
    dispatch_async(dispatch_get_main_queue(), ^{
        if (object != self->_playerItem) return;
        if (self->_playerItem.status == AVPlayerItemStatusReadyToPlay && !self->_started) {
            self->_started = YES;
            self->_failures = 0;
            self->_error = nil;
            double d = CMTimeGetSeconds(self->_playerItem.duration);
            if (isfinite(d) && d > 1) self->_duration = d;
            if (!self->_paused) [self->_player play];      // paused while it was loading
            [self frkEvent:FRKAudioStart];
            [self frkChanged];
        } else if (self->_playerItem.status == AVPlayerItemStatusFailed) {
            [self frkPlaybackError:self->_playerItem.error];
        }
    });
}

- (void)frkItemFailed:(NSNotification *)n {
    NSError *e = n.userInfo[AVPlayerItemFailedToPlayToEndTimeErrorKey];
    id item = n.object;
    dispatch_async(dispatch_get_main_queue(), ^{ if (item == self->_playerItem) [self frkPlaybackError:e]; });
}

- (void)frkPlaybackError:(NSError *)error {
    FRKLog(@"audio playback error (attempt %ld): %@", (long)_attempt, error);
    // A file whose metadata looked compatible but isn't: ask the resolver for another way.
    if (_retryable) {
        _attempt++;
        [self frkLeaveTrack];
        [self frkOpen];
        return;
    }
    [self frkTrackFailed:error.localizedDescription ?: @"Playback failed."];
}

// Skip a song that won't play; give up after several in a row.
- (void)frkTrackFailed:(NSString *)message {
    FRKLog(@"audio queue: skipping track: %@", message);
    [self frkLeaveTrack];
    [self frkTeardown];
    _failures++;
    BOOL more = _index + 1 < (NSInteger)_queue.count || _repeat == FRKRepeatAll;
    if (_failures >= MIN((NSUInteger)3, (NSUInteger)_queue.count) || !more) {
        _error = [message copy];       // set first: Now Playing reads it when stop notifies
        [self stop];
        return;
    }
    _index = (_index + 1) % (NSInteger)_queue.count;
    BOOL paused = _paused;
    [self frkStartTrack];
    _paused = paused;                  // a song that fails while paused must not start the next one
    _error = [message copy];           // frkOpen cleared it; Now Playing says why a song was skipped
    [self frkChanged];
}

- (void)frkEnded:(NSNotification *)n {
    id item = n.object;
    dispatch_async(dispatch_get_main_queue(), ^{
        if (item && item != self->_playerItem) return;
        if (!self->_active || !self->_started || self->_ended) return;
        self->_ended = YES;            // guards against a second end signal
        [self frkAdvance];
    });
}

- (void)frkTeardown {
    if (_observing) { [_playerItem removeObserver:self forKeyPath:@"status" context:kFRKAudioCtx]; _observing = NO; }
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc removeObserver:self name:AVPlayerItemDidPlayToEndTimeNotification object:nil];
    [nc removeObserver:self name:AVPlayerItemFailedToPlayToEndTimeNotification object:nil];
    [_player pause];
    _player = nil; _playerItem = nil;
}

- (void)frkTick {
    if (!_active || !_player || !_started || _paused || _ended) return;
    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
    if (now - _lastReport > _frkReportInterval) [self frkEvent:FRKAudioProgress];
    if (now - _lastActivity > 20) {        // don't let the box go to sleep mid-album
        _lastActivity = now;
        @try { [BRC(BRBackgroundTaskManager) holdOffBackgroundTasks]; } @catch (NSException *e) {}
    }
    if (_seekPending) { _lastMoved = now; return; }
    // iOS 8's AVPlayer doesn't resume by itself after a stall.
    if (_player.rate == 0 && (_playerItem.playbackLikelyToKeepUp || _playerItem.playbackBufferFull)) [_player play];
    // Converted streams can end a little short of the advertised length, so the
    // end notification never arrives. A stall right at the end is the end.
    double pos = self.position;
    if (fabs(pos - _lastPos) > 0.05) { _lastPos = pos; _lastMoved = now; }
    else if (_duration > 0 && _duration - pos < 6 && now - _lastMoved > 3) {
        FRKLog(@"audio queue: stream stopped %.1fs before its end; treating as finished", _duration - pos);
        [self frkEnded:nil];
    }
}

@end
