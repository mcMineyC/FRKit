// The process-wide registry of media sources.
//
// It is a dictionary hung on [NSProcessInfo processInfo] under a selector, because selectors are
// the one thing every copy of FRKit in the process agrees on. Its contents (keep these stable):
//   sources   {identifier: entry}; main thread
//   settings  {several: NSNumber BOOL}; main thread
//   holders   set of audio session owners; any thread, inside @synchronized (holders)
// An entry:
//   name      NSString                owner     NSValue pointer to the publishing FRKMediaSource
//   status    NSDictionary *(^)(void) the FRKMediaStatus and FRKMediaInfo properties by name; nil = nothing
//   command   void (^)(NSInteger command, double value)
//   queue     NSArray *(^)(void)      strings
//   on        NSNumber BOOL: playing or loading at the last change
//   shownAt, playedAt                 NSNumber: when it appeared, and last started playing

#import "FRKit.h"
#import <AVFoundation/AVFoundation.h>

NSString *const FRKMediaChanged = @"FRKMediaChanged";

typedef NSDictionary *(^FRKWireStatus)(void);
typedef void (^FRKWireCommand)(NSInteger command, double value);
typedef NSArray *(^FRKWireQueue)(void);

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
@implementation FRKMediaSource

- (instancetype)initWithKind:(NSString *)kind {
    if ((self = [super init])) {
        FRKConfig *c = FRKRuntimeConfig();
        _identifier = [NSString stringWithFormat:@"%@.%@", c.appName.lowercaseString ?: @"app", kind];
        _name = [c.displayName ?: @"App" copy];
    }
    return self;
}

// The blocks in the registry must not keep the source (and with it a player) alive.
- (NSMutableDictionary *)frkEntry {
    __weak FRKMediaSource *me = self;
    FRKWireStatus status = ^NSDictionary *{ FRKMediaSource *s = me; return s.frkStatus ? [s.frkStatus() frkWire] : nil; };
    FRKWireCommand command = ^(NSInteger c, double v) { FRKMediaSource *s = me; if (s.frkCommand) s.frkCommand(c, v); };
    FRKWireQueue queue = ^NSArray *{ FRKMediaSource *s = me; return s.frkQueue ? s.frkQueue() : nil; };
    return [@{@"name": _name ?: @"", @"owner": [NSValue valueWithNonretainedObject:self], @"status": [status copy],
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
}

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
