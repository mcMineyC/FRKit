// FRKNowPlaying: FRKNowPlayingView on a screen, its options menu, and when the screen opens and closes.

#import "FRKit.h"

@implementation FRKNowPlaying {
    FRKNowPlayingView *_view;
    NSArray *_items;
    NSInteger _start;
    BOOL _shuffle, _preferQueue, _byUser;
    NSString *_source, *_told;      // _told: the source that knows it is on screen
}

- (id)init {
    if ((self = [super init])) _frkClosesWhenDone = YES;
    return self;
}

- (instancetype)initWithSource:(NSString *)identifier {
    if ((self = [self init])) _source = [identifier copy];
    return self;
}

- (instancetype)initWithItems:(NSArray *)items index:(NSInteger)index shuffle:(BOOL)shuffle {
    if ((self = [self init])) { _items = items; _start = index; _shuffle = shuffle; _preferQueue = YES; }
    return self;
}

// ---- opening and closing ----
// Now Playing screens in the stack, by selector, not class: they may be another app's copy of this one.
static NSArray *FRKNowPlayingScreens(void) {
    NSMutableArray *out = [NSMutableArray array];
    for (id c in [[FRKApplicationStack() controllers] copy]) if ([c respondsToSelector:@selector(frkShowSource:)]) [out addObject:c];
    return out;
}

+ (void)frkPresentSource:(NSString *)identifier {
    BRControllerStack *stack = FRKApplicationStack();
    id top = [stack peekController];
    if ([top respondsToSelector:@selector(frkShowSource:)]) { [top frkShowSource:identifier]; return; }
    for (id c in FRKNowPlayingScreens()) [stack removeController:c];
    FRKLog(@"now playing: showing %@ over %@", identifier, [top class]);
    [stack pushController:[[self alloc] initWithSource:identifier]];
}

+ (void)frkPresent {
    id open = FRKNowPlayingScreens().lastObject;
    BRControllerStack *stack = FRKApplicationStack();
    if (!open) [self frkPresentSource:nil];
    else if ([stack peekController] != open) [stack popToController:open];      // what is above it belongs to it
}

+ (BOOL)frkOpenSource:(NSString *)identifier {
    NSString *why = [FRKMediaCenter openingInhibitor];
    if (why) { FRKLog(@"now playing: not opening for %@: %@", identifier, why); return NO; }
    id top = [FRKApplicationStack() peekController];
    BOOL inFront = [top respondsToSelector:@selector(frkShowSource:)];
    if (!inFront && FRKNowPlayingScreens().count) return NO;        // the user is in its options
    FRKWake();
    if (inFront) { [top frkShowSource:identifier]; return YES; }
    // Give the display a moment after waking before pushing a screen.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        @try {
            if ([FRKMediaCenter session:identifier].active && ![FRKMediaCenter openingInhibitor]) [self frkPresentSource:identifier];
        } @catch (NSException *e) { FRKLog(@"now playing: open failed: %@ %@", e, e.callStackSymbols); }
    });
    return YES;
}

+ (void)frkCloseSource:(NSString *)identifier {
    BRControllerStack *stack = FRKApplicationStack();
    for (id c in FRKNowPlayingScreens()) {
        if (![[c frkSource] isEqualToString:identifier]) continue;
        if ([stack peekController] == c) [stack popController]; else [stack removeController:c];
    }
}

// Tells the sources which of them is on screen. nil: none.
- (void)frkTell:(NSString *)identifier {
    if (identifier == _told || [identifier isEqualToString:_told]) return;
    NSString *old = _told;
    _told = [identifier copy];
    [FRKMediaCenter frkScreenOf:old opened:NO byUser:_byUser];
    [FRKMediaCenter frkScreenOf:identifier opened:YES byUser:NO];
}

// ---- screen ----
- (NSString *)frkSource { return _view ? _view.frkSource : _source; }
- (void)frkShowSource:(NSString *)identifier { _source = [identifier copy]; _view.frkSource = identifier; }
- (void)setFrkHint:(NSString *)hint { _frkHint = [hint copy]; _view.frkHint = hint; }

- (void)frkBuild {
    [super frkBuild];
    _view = [[FRKNowPlayingView alloc] initWithFrame:self.frkRoot.bounds];
    _view.frkHint = _frkHint;
    __weak FRKNowPlaying *me = self;
    _view.frkOnToast = ^(NSString *text) { [me frkToast:text]; };
    _view.frkOnShow = ^(FRKMediaSession *s) { [me frkNotice:nil]; [me frkTell:s.identifier]; };
    _view.frkOnEmpty = ^BOOL(NSString *error, BOOL ended) { return [me frkEmpty:error ended:ended]; };
    [self.frkRoot addSubview:_view];
}

- (void)frkAppear:(BOOL)first {
    if (first && _items.count) [[FRKAudioQueue shared] play:_items index:_start shuffle:_shuffle];
    _items = nil;
    if (first && _preferQueue && ([FRKAudioQueue shared].current || [FRKAudioQueue shared].error.length))
        _source = [FRKAudioQueue shared].sourceIdentifier;
    if (first) _view.frkSource = _source;
    [_view frkStart];
    [super frkAppear:first];
}

- (void)frkDisappear:(BOOL)final {
    [_view frkStop];
    if (final) [self frkTell:nil];
    [super frkDisappear:final];
}

// The source ended or was stopped: go back, unless there's an error to read.
- (BOOL)frkEmpty:(NSString *)error ended:(BOOL)ended {
    if (ended && !error.length && _frkClosesWhenDone && [self frkAlive] && [[self stack] peekController] == self) {
        __weak FRKNowPlaying *me = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            FRKNowPlaying *np = me;
            if ([np frkAlive] && np && ![np->_view frkSession]) [np frkPop];
        });
        return YES;
    }
    [self frkTell:nil];
    NSString *text = _frkEmptyText ? _frkEmptyText() : nil;
    [self frkNotice:error.length ? [NSString stringWithFormat:@"Playback stopped.\n%@\n\nPress Menu to go back.", error]
                                 : text ?: @"Nothing is playing."];
    return NO;
}

// ---- options ----
- (void)frkShowQueue {
    __weak FRKNowPlaying *me = self;
    NSString *source = self.frkSource;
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
        if (s) [items addObject:[FRKMenuItem title:[@"Open " stringByAppendingString:s.name] value:@"" action:^{ [s openApp]; }]];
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
- (BOOL)frkWantsHold:(FRKKey)key { return key == FRKKeyPlayPause; }
- (BOOL)frkWantsRepeat:(FRKKey)key { return [_view frkWantsRepeat:key]; }

- (BOOL)frkKey:(FRKKey)key repeat:(BOOL)isRepeat {
    if ([super frkKey:key repeat:isRepeat] || [_view frkKey:key repeat:isRepeat]) return YES;
    if (key == FRKKeyMenu) { _byUser = YES; return NO; }        // pops
    if (key == FRKKeyPlayPauseHold || key == FRKKeyDown) [self frkShowQueue];
    return key != FRKKeyMenu;
}

- (void)frkKeyUp:(FRKKey)key {
    [super frkKeyUp:key];
    [_view frkKeyUp:key];
}

@end
