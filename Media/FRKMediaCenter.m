// The process-wide registry of media sources.
//
// It is a dictionary hung on [NSProcessInfo processInfo] under a selector, because selectors are
// the one thing every copy of FRKit in the process agrees on. Its contents (keep these stable):
//   sources   {identifier: entry}; main thread
//   settings  {several: NSNumber BOOL, inhibitors: set of owners, shortcut: NSNumber BOOL (a copy of
//             FRKit has installed the Play/Pause shortcut), apps: {path of the app's binary: app}}; main thread
//   holders   set of audio session owners; any thread, inside @synchronized (holders)
// An app: name NSString, inhibits NSNumber *(^)(void) (BOOL: Now Playing doesn't open while the app is open).
// An entry:
//   name      NSString                owner     NSValue pointer to the publishing FRKMediaSource
//   status    NSDictionary *(^)(void) the FRKMediaStatus and FRKMediaInfo properties by name; nil = nothing
//   command   void (^)(NSInteger command, double value)
//   queue     NSArray *(^)(void)      strings
//   openApp   void (^)(void)          view      UIView *(^)(CGRect); may give nil
//   screen    void (^)(BOOL opened, BOOL byUser): it is, or no longer is, on a Now Playing screen
//   on        NSNumber BOOL: playing or loading at the last change
//   shownAt, playedAt                 NSNumber: when it appeared, and last started playing

#import "FRKit.h"
#import <AVFoundation/AVFoundation.h>

NSString *const FRKMediaChanged = @"FRKMediaChanged";

typedef NSDictionary *(^FRKWireStatus)(void);
typedef void (^FRKWireCommand)(NSInteger command, double value);
typedef NSArray *(^FRKWireQueue)(void);
typedef UIView *(^FRKWireView)(CGRect frame);
typedef void (^FRKWireScreen)(BOOL opened, BOOL byUser);

// ---- registry ----------------------------------------------------------------
static NSString *FRKMediaSettingsPath(void) {
    NSString *lib = NSSearchPathForDirectoriesInDomains(NSLibraryDirectory, NSUserDomainMask, YES).firstObject;
    return [lib stringByAppendingPathComponent:@"Preferences/org.frkit.media.plist"];
}

static NSDictionary *FRKRegistry(void) {
    NSProcessInfo *anchor = [NSProcessInfo processInfo];
    const void *key = sel_registerName("frkMediaRegistry");
    @synchronized (anchor) {
        NSDictionary *r = objc_getAssociatedObject(anchor, key);
        if (!r) {
            NSNumber *several = [NSDictionary dictionaryWithContentsOfFile:FRKMediaSettingsPath()][@"several"];
            if (![several isKindOfClass:[NSNumber class]]) several = @YES;
            r = @{@"sources": [NSMutableDictionary dictionary], @"holders": [NSMutableSet set],
                  @"settings": [@{@"several": several} mutableCopy]};
            objc_setAssociatedObject(anchor, key, r, OBJC_ASSOCIATION_RETAIN);
        }
        return r;
    }
}

static void FRKPostMediaChanged(void) {
    [[NSNotificationCenter defaultCenter] postNotificationName:FRKMediaChanged object:nil];
}

// ---- status on the wire --------------------------------------------------------
@implementation FRKMediaInfo
@end

@implementation FRKMediaStatus

- (instancetype)init {
    if ((self = [super init])) { _volume = -1; _position = -1; _info = [[FRKMediaInfo alloc] init]; }
    return self;
}

+ (NSArray *)frkInfoKeys { return @[@"title", @"artist", @"album", @"detail", @"artURL", @"backdropURL", @"artworkData"]; }
+ (NSArray *)frkKeys {
    return @[@"state", @"video", @"position", @"duration", @"index", @"count", @"volume", @"muted", @"shuffle",
             @"repeat", @"commands", @"origin", @"upNext", @"error", @"tint", @"accent"];
}

- (NSDictionary *)frkWire {
    NSMutableDictionary *d = [NSMutableDictionary dictionary];
    for (NSString *k in [FRKMediaStatus frkInfoKeys]) { id v = [_info valueForKey:k]; if (v) d[k] = v; }
    for (NSString *k in [FRKMediaStatus frkKeys]) { id v = [self valueForKey:k]; if (v) d[k] = v; }
    return d;
}

+ (FRKMediaStatus *)frkFromWire:(NSDictionary *)d {
    if (!d) return nil;
    FRKMediaStatus *s = [[FRKMediaStatus alloc] init];
    for (NSString *k in [self frkInfoKeys]) if (d[k]) [s.info setValue:d[k] forKey:k];
    for (NSString *k in [self frkKeys]) if (d[k]) [s setValue:d[k] forKey:k];
    s.info.duration = s.duration;
    return s;
}

@end

static BOOL FRKStateIsOn(FRKMediaState s) { return s == FRKMediaPlaying || s == FRKMediaLoading; }

// ---- publishing ----------------------------------------------------------------
@implementation FRKMediaSource {
    BOOL _playing;                  // stays YES while loading, e.g. between tracks
    NSTimeInterval _pausedAt;       // 0: it has not played since it appeared
    NSString *_title;
}

- (instancetype)initWithKind:(NSString *)kind {
    if ((self = [super init])) {
        FRKConfig *c = FRKRuntimeConfig();
        _identifier = [NSString stringWithFormat:@"%@.%@", c.appName.lowercaseString ?: @"app", kind];
        _name = [c.displayName ?: @"App" copy];
        _frkReopenAfter = 10;
    }
    return self;
}

// The blocks in the registry must not keep the source (and with it a player) alive.
- (NSMutableDictionary *)frkEntry {
    __weak FRKMediaSource *me = self;
    FRKWireStatus status = ^NSDictionary *{ FRKMediaSource *s = me; return s.frkStatus ? [s.frkStatus() frkWire] : nil; };
    FRKWireCommand command = ^(NSInteger c, double v) { FRKMediaSource *s = me; if (s.frkCommand) s.frkCommand(c, v); };
    FRKWireQueue queue = ^NSArray *{ FRKMediaSource *s = me; return s.frkQueue ? s.frkQueue() : nil; };
    FRKWireView view = ^UIView *(CGRect f) { FRKMediaSource *s = me; return s.frkMakeView ? s.frkMakeView(f) : nil; };
    FRKWireScreen screen = ^(BOOL opened, BOOL byUser) {
        FRKMediaSource *s = me;
        if (opened && s.frkOnOpen) s.frkOnOpen();
        if (!opened && s.frkOnClose) s.frkOnClose(byUser);
    };
    return [@{@"openApp": [^{ FRKOpenApp(); } copy], @"view": [view copy], @"screen": [screen copy], @"name": _name ?: @"", @"owner": [NSValue valueWithNonretainedObject:self], @"status": [status copy],
              @"command": [command copy], @"queue": [queue copy]} mutableCopy];
}

- (BOOL)frkOwns:(NSDictionary *)entry { return [entry[@"owner"] isEqual:[NSValue valueWithNonretainedObject:self]]; }

- (void)frkChanged {
    if (![NSThread isMainThread]) { dispatch_async(dispatch_get_main_queue(), ^{ [self frkChanged]; }); return; }
    NSMutableDictionary *sources = FRKRegistry()[@"sources"], *e = sources[_identifier];
    if (![self frkOwns:e]) sources[_identifier] = e = [self frkEntry];
    FRKMediaStatus *s = _frkStatus ? _frkStatus() : nil;
    NSNumber *now = @([NSDate timeIntervalSinceReferenceDate]);
    if (!s || s.state == FRKMediaStopped) [e removeObjectForKey:@"shownAt"];
    else if (!e[@"shownAt"]) e[@"shownAt"] = now;
    BOOL on = FRKStateIsOn(s.state), was = [e[@"on"] boolValue];
    e[@"on"] = @(on);
    if (on && !was) {
        e[@"playedAt"] = now;
        FRKLog(@"media: %@ started", _identifier);
        if (!FRKMediaCenter.allowsSeveral) [FRKMediaCenter pauseAllExcept:_identifier];
    }
    FRKPostMediaChanged();
    if ([self frkStarts:s] && _frkOpensNowPlaying) [self frkOpen];
}

// YES when this is news: it starts playing, and not as the end of a short pause (some sources flap between the two).
- (BOOL)frkStarts:(FRKMediaStatus *)s {
    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
    if (!s || s.state == FRKMediaStopped) { _playing = NO; _pausedAt = 0; _title = nil; return NO; }
    if (s.state == FRKMediaPaused && _playing) { _playing = NO; _pausedAt = now; }
    if (s.state != FRKMediaPlaying) return NO;
    BOOL resumed = _playing || (_pausedAt && now - _pausedAt < _frkReopenAfter && [_title isEqualToString:s.info.title ?: @""]);
    _playing = YES;
    _title = [s.info.title ?: @"" copy];
    return !resumed;
}

- (BOOL)frkOpen { return (!_frkShouldOpen || _frkShouldOpen()) && [FRKNowPlaying frkOpenSource:_identifier]; }
- (void)frkClose { [FRKNowPlaying frkCloseSource:_identifier]; }

- (void)frkRemove {
    NSMutableDictionary *sources = FRKRegistry()[@"sources"];
    if (![self frkOwns:sources[_identifier]]) return;      // another object publishes under this name now
    [sources removeObjectForKey:_identifier];
    FRKPostMediaChanged();
}

@end

// ---- showing and controlling ---------------------------------------------------
@implementation FRKMediaSession {
    NSDictionary *_entry;
}

- (instancetype)initWithIdentifier:(NSString *)identifier entry:(NSDictionary *)entry {
    if ((self = [super init])) {
        _identifier = [identifier copy];
        _name = [entry[@"name"] copy];
        _entry = entry;
        FRKWireStatus status = entry[@"status"];
        _status = [FRKMediaStatus frkFromWire:status ? status() : nil];
        if (!_status) return nil;
    }
    return self;
}

- (BOOL)active { return FRKStateIsOn(_status.state); }
- (BOOL)can:(FRKMediaCommand)command { return (_status.commands & FRKMediaMask(command)) != 0; }

- (NSArray *)queue {
    FRKWireQueue q = _entry[@"queue"];
    return (q ? q() : nil) ?: @[];
}

- (BOOL)send:(FRKMediaCommand)command value:(double)value {
    FRKWireCommand c = _entry[@"command"];
    if (!c || ![self can:command]) return NO;
    c(command, value);
    return YES;
}

- (void)openApp {
    void (^open)(void) = _entry[@"openApp"];
    FRKLog(@"media: opening the app of %@", _identifier);
    if (open) open();
}

- (UIView *)makeView:(CGRect)frame { FRKWireView v = _entry[@"view"]; return v ? v(frame) : nil; }

- (BOOL)togglePause { return [self send:self.active ? FRKMediaPause : FRKMediaPlay value:0]; }

@end

@implementation FRKMediaCenter

+ (FRKMediaSession *)session:(NSString *)identifier {
    NSDictionary *e = identifier ? FRKRegistry()[@"sources"][identifier] : nil;
    return e ? [[FRKMediaSession alloc] initWithIdentifier:identifier entry:e] : nil;
}

// Everything that is playing or paused, sorted by a time in the entry, newest first.
+ (NSArray *)frkSessionsBy:(NSString *)time {
    NSDictionary *sources = [FRKRegistry()[@"sources"] copy];
    NSArray *ids = [sources.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
        NSComparisonResult r = [sources[b][time] ?: @0 compare:sources[a][time] ?: @0];
        return r == NSOrderedSame ? [a compare:b] : r;
    }];
    NSMutableArray *out = [NSMutableArray array];
    for (NSString *i in ids) {
        FRKMediaSession *s = [self session:i];
        if (s && s.status.state != FRKMediaStopped) [out addObject:s];
    }
    return out;
}

+ (NSArray *)sessions { return [self frkSessionsBy:@"shownAt"]; }

+ (FRKMediaSession *)current {
    NSArray *all = [self frkSessionsBy:@"playedAt"];
    for (FRKMediaSession *s in all) if (s.active) return s;
    return all.firstObject;
}

+ (void)pauseAllExcept:(NSString *)identifier {
    for (FRKMediaSession *s in [self sessions])
        if (s.active && ![s.identifier isEqualToString:identifier]) {
            BOOL ok = [s send:FRKMediaPause value:0];
            FRKLog(@"media: pausing %@%@", s.identifier, ok ? @"" : @": it can't be paused");
        }
}

// ---- opening ----
static id FRKSetting(NSString *key, Class cls) {
    NSMutableDictionary *settings = FRKRegistry()[@"settings"];
    if (!settings[key]) settings[key] = [[cls alloc] init];
    return settings[key];
}

static NSString *FRKBinaryOf(Class cls) { const char *p = class_getImageName(cls); return p ? @(p) : @""; }

+ (void)frkRegisterApp {
    NSNumber *(^inhibits)(void) = ^NSNumber *{ return @(FRKRuntimeConfig().inhibitsNowPlaying); };
    FRKSetting(@"apps", [NSMutableDictionary class])[FRKBinaryOf(self)] =
        @{@"name": FRKRuntimeConfig().displayName ?: @"", @"inhibits": [inhibits copy]};
    [self frkInstallShortcut];
}

// ---- holding Play/Pause anywhere opens Now Playing ----
// By class name: the player may be a stock one, or another app's copy of FRKPlayer.
static BOOL FRKIsVideoScreen(id controller) {
    NSString *name = NSStringFromClass([controller class]);
    for (NSString *w in @[@"Player", @"Video", @"Movie"]) if ([name rangeOfString:w].location != NSNotFound) return YES;
    return NO;
}

// NO: the screen in front gets the key.
static BOOL FRKShortcutApplies(void) {
    id top = [FRKApplicationStack() peekController];
    if (!top || FRKIsVideoScreen(top) || [top respondsToSelector:@selector(frkShowSource:)]) return NO;
    return !([top respondsToSelector:@selector(frkWantsHold:)] && [top frkWantsHold:FRKKeyPlayPause]);
}

// Every remote event goes through -[BRApplication postEvent:]. Hooked once per process, by the first app that loads.
+ (void)frkInstallShortcut {
    NSMutableDictionary *settings = FRKRegistry()[@"settings"];
    if ([settings[@"shortcut"] boolValue]) return;
    SEL sel = @selector(postEvent:);
    Method method = class_getInstanceMethod(BRC(BRApplication), sel);
    if (!method) { FRKLog(@"now playing: no postEvent:, so no shortcut"); return; }
    settings[@"shortcut"] = @YES;
    void (*original)(id, SEL, id) = (void (*)(id, SEL, id))method_getImplementation(method);
    __block BOOL taken = NO;            // the press was ours, so the release is too
    method_setImplementation(method, imp_implementationWithBlock(^(id app, BREvent *event) {
        @try {
            if ([NSThread isMainThread] && [event remoteAction] == kBRPlayPauseHold) {
                if ([event value] == 1) {
                    taken = FRKShortcutApplies();
                    // Later, not in the middle of an event.
                    if (taken) dispatch_async(dispatch_get_main_queue(), ^{
                        @try { FRKWake(); [FRKNowPlaying frkPresent]; }
                        @catch (NSException *e) { FRKLog(@"now playing: shortcut failed: %@ %@", e, e.callStackSymbols); }
                    });
                }
                if (taken) return;
            }
        } @catch (NSException *e) { FRKLog(@"now playing: shortcut: %@", e); }
        original(app, sel, event);
    }));
}

+ (void)inhibitOpening:(NSString *)owner { [(NSMutableSet *)FRKSetting(@"inhibitors", [NSMutableSet class]) addObject:owner]; }
+ (void)allowOpening:(NSString *)owner { [(NSMutableSet *)FRKSetting(@"inhibitors", [NSMutableSet class]) removeObject:owner]; }

+ (NSString *)openingInhibitor {
    NSString *owner = [(NSMutableSet *)FRKSetting(@"inhibitors", [NSMutableSet class]) anyObject];
    if (owner) return [owner stringByAppendingString:@" inhibits it"];
    NSDictionary *apps = FRKSetting(@"apps", [NSMutableDictionary class]);
    NSArray *stack = [[FRKApplicationStack() controllers] copy];
    for (id c in stack) {
        if ([c respondsToSelector:@selector(frkShowSource:)]) return nil;     // Now Playing, and what it opened
        NSDictionary *app = apps[FRKBinaryOf([c class])];
        NSNumber *(^inhibits)(void) = app[@"inhibits"];
        if (inhibits && [inhibits() boolValue]) return [app[@"name"] stringByAppendingString:@" is open"];
    }
    id top = stack.lastObject;
    return FRKIsVideoScreen(top) ? [NSStringFromClass([top class]) stringByAppendingString:@" is in front"] : nil;
}

+ (void)frkScreenOf:(NSString *)identifier opened:(BOOL)opened byUser:(BOOL)byUser {
    FRKWireScreen screen = identifier ? FRKRegistry()[@"sources"][identifier][@"screen"] : nil;
    if (screen) screen(opened, byUser);
}

+ (BOOL)allowsSeveral { return [FRKRegistry()[@"settings"][@"several"] boolValue]; }

+ (void)setAllowsSeveral:(BOOL)several {
    FRKRegistry()[@"settings"][@"several"] = @(several);
    if (![@{@"several": @(several)} writeToFile:FRKMediaSettingsPath() atomically:YES])
        FRKLog(@"media: could not write %@", FRKMediaSettingsPath());
    if (!several) [self pauseAllExcept:[self current].identifier];
    FRKPostMediaChanged();
}

@end

// ---- the shared audio session ----------------------------------------------------
void FRKAudioSessionHold(NSString *owner) {
    NSMutableSet *holders = FRKRegistry()[@"holders"];
    @synchronized (holders) {
        [holders addObject:owner];
        NSError *e = nil;
        AVAudioSession *s = [AVAudioSession sharedInstance];
        if (![s setCategory:AVAudioSessionCategoryPlayback error:&e] || ![s setActive:YES error:&e]) FRKLog(@"audio session: %@", e);
    }
}

void FRKAudioSessionRelease(NSString *owner) {
    NSMutableSet *holders = FRKRegistry()[@"holders"];
    @synchronized (holders) {
        if (![holders containsObject:owner]) return;
        [holders removeObject:owner];
        if (holders.count) { FRKLog(@"audio session: %@ is done; still used by %@", owner, [holders.allObjects componentsJoinedByString:@", "]); return; }
        [[AVAudioSession sharedInstance] setActive:NO withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation error:NULL];
    }
}
