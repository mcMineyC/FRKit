// FRKCodeScreen: shows a code and polls until another device confirms it.

#import "FRKit.h"

@implementation FRKCodeScreen {
    UILabel *_titleLabel, *_codeLabel, *_messageLabel;
    NSTimer *_timer;
    BOOL _checking;
    NSUInteger _gen;
}

- (instancetype)init {
    if ((self = [super init])) { _frkPollInterval = 3; _frkTitle = @"Quick Connect"; }
    return self;
}

- (void)frkBuild {
    [super frkBuild];
    CGSize s = self.frkRoot.bounds.size;
    CGFloat w = FRKP(900), x = floor((s.width - w) / 2);
    _titleLabel = FRKLabel(FRKLightFont(36), FRKColorText, 1);
    _titleLabel.textAlignment = NSTextAlignmentCenter;
    _titleLabel.frame = CGRectMake(x, FRKP(150), w, FRKP(48));
    [self.frkRoot addSubview:_titleLabel];
    _codeLabel = FRKLabel(FRKFont(84), [FRKTheme shared].accentText, 1);
    _codeLabel.textAlignment = NSTextAlignmentCenter;
    _codeLabel.frame = CGRectMake(x, FRKP(240), w, FRKP(110));
    [self.frkRoot addSubview:_codeLabel];
    _messageLabel = FRKLabel(FRKFont(20), FRKColorDim, 0);
    _messageLabel.textAlignment = NSTextAlignmentCenter;
    _messageLabel.frame = CGRectMake(x, FRKP(380), w, FRKP(120));
    [self.frkRoot addSubview:_messageLabel];
    _titleLabel.text = _frkTitle;
}

- (void)frkAppear:(BOOL)first {
    [super frkAppear:first];
    if (first || !_timer) [self frkRestart];
}

- (void)frkDisappear:(BOOL)final {
    [_timer invalidate]; _timer = nil;
    [super frkDisappear:final];
}

- (void)frkRestart {
    NSUInteger gen = ++_gen;
    [_timer invalidate]; _timer = nil;
    _frkCode = nil;
    _codeLabel.text = @""; _messageLabel.text = @"";
    [self frkNotice:@"Getting a code…"];
    if (!_frkOnStart) return;
    __weak FRKCodeScreen *me = self;
    _frkOnStart(self, ^(NSString *code, NSString *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            FRKCodeScreen *s = me;
            if (!s || gen != s->_gen || ![s frkAlive]) return;
            if (!code.length) { [s frkNotice:error.length ? error : @"No code is available."]; return; }
            [s frkNotice:nil];
            s->_frkCode = [code copy];
            s->_codeLabel.text = code;
            s->_messageLabel.text = s->_frkMessage;
            s->_timer = [NSTimer scheduledTimerWithTimeInterval:s->_frkPollInterval target:s selector:@selector(frkPoll)
                                                       userInfo:nil repeats:YES];
        });
    });
}

- (void)frkPoll {
    if (_checking || !_frkOnPoll || !_frkCode) return;
    _checking = YES;
    NSUInteger gen = _gen;
    __weak FRKCodeScreen *me = self;
    _frkOnPoll(self, ^(BOOL finished) {
        dispatch_async(dispatch_get_main_queue(), ^{
            FRKCodeScreen *s = me;
            if (!s) return;
            s->_checking = NO;
            if (finished && gen == s->_gen) { [s->_timer invalidate]; s->_timer = nil; }
        });
    });
}

@end
