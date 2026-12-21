// FRKBaseListScreen: the shared behaviour of the list screens. Subclasses only change the look.

#import "FRKit.h"

@implementation FRKBaseListScreen {
    FRKList *_list;
    UILabel *_titleLabel, *_footerLabel;
    BOOL _reloadedOnce;
}

- (instancetype)initWithTitle:(NSString *)title {
    if ((self = [super init])) _frkTitle = [title copy];
    return self;
}

+ (instancetype)listWithTitle:(NSString *)title items:(NSArray *(^)(void))items {
    FRKBaseListScreen *s = [[self alloc] initWithTitle:title];
    s.frkItemsBlock = items;
    return s;
}

- (FRKList *)frkList { return _list; }
- (UILabel *)frkTitleLabel { return _titleLabel; }
- (UILabel *)frkFooterLabel { return _footerLabel; }

- (void)setFrkTitle:(NSString *)title { _frkTitle = [title copy]; _titleLabel.text = title; }
- (void)setFrkFooter:(NSString *)footer { _frkFooter = [footer copy]; _footerLabel.text = footer; }

// ---- layout ----
- (void)frkBuildBackground {}
- (void)frkBuildSide {}

- (CGRect)frkTitleFrame {
    CGSize s = self.frkRoot.bounds.size;
    CGFloat w = FRKP(760);
    return CGRectMake(floor((s.width - w) / 2), FRKP(60), w, FRKP(48));
}
- (UIFont *)frkTitleFont { return FRKLightFont(36); }
- (NSTextAlignment)frkTitleAlignment { return NSTextAlignmentCenter; }
- (CGRect)frkListFrame {
    CGSize s = self.frkRoot.bounds.size;
    CGFloat w = FRKP(760);
    return CGRectMake(floor((s.width - w) / 2), FRKP(140), w, s.height - FRKP(290));
}
- (CGRect)frkFooterFrame {
    CGSize s = self.frkRoot.bounds.size;
    CGFloat w = FRKP(760);
    return CGRectMake(floor((s.width - w) / 2), s.height - FRKP(130), w, FRKP(80));
}
- (FRKList *)frkMakeList:(CGRect)frame { return [[FRKList alloc] initWithFrame:frame]; }

- (void)frkBuild {
    [super frkBuild];       // runs the frkOnBuild block, if any
    [self frkBuildBackground];
    _titleLabel = FRKLabel([self frkTitleFont], FRKColorText, 1);
    _titleLabel.textAlignment = [self frkTitleAlignment];
    _titleLabel.frame = [self frkTitleFrame];
    _titleLabel.text = _frkTitle;
    [self.frkRoot addSubview:_titleLabel];
    _list = [self frkMakeList:[self frkListFrame]];
    __weak FRKBaseListScreen *me = self;
    _list.frkOnFocus = ^(FRKList *list, FRKListItem *item) { [me frkFocusChanged:item]; };
    [self.frkRoot addSubview:_list];
    _footerLabel = FRKLabel(FRKFont(18), FRKColorDim, 3);
    _footerLabel.textAlignment = NSTextAlignmentCenter;
    _footerLabel.frame = [self frkFooterFrame];
    _footerLabel.text = _frkFooter;
    [self.frkRoot addSubview:_footerLabel];
    [self frkBuildSide];
}

// ---- behaviour ----
- (NSArray *)frkItems { return _frkItemsBlock ? _frkItemsBlock() : @[]; }

- (void)frkFocusChanged:(FRKListItem *)item { if (_frkOnFocus) _frkOnFocus(self, item); }

- (void)frkSelect:(FRKListItem *)item {
    if (!item.action) return;
    item.action();
    if ([self frkAlive]) [self frkReload];
}

- (BOOL)frkPlayPause:(FRKListItem *)item { return _frkOnPlayPause ? _frkOnPlayPause(self, item) : NO; }

- (void)frkReload {
    if (!_list) return;
    NSArray *items = nil;
    @try { items = [self frkItems]; } @catch (NSException *e) { FRKLog(@"%@ reload: %@", [self class], e); return; }
    if (!_reloadedOnce && items.count) {
        _reloadedOnce = YES;
        _list.frkIndex = _frkInitialIndex;      // applied by the next frkItems
        _list.frkItems = items;
        if (_frkInitialKey) [_list frkFocusKey:_frkInitialKey];
    } else {
        _list.frkItems = items;
    }
    [self frkFocusChanged:_list.frkFocusedItem];
}

- (void)frkAppear:(BOOL)first { [self frkReload]; [super frkAppear:first]; }

- (BOOL)frkKey:(FRKKey)key repeat:(BOOL)isRepeat {
    if ([super frkKey:key repeat:isRepeat]) return YES;      // a frkOnKey block gets first say
    FRKListItem *item = _list.frkFocusedItem;
    if (!item) return NO;                                    // empty: Menu pops, the rest is swallowed
    switch (key) {
        case FRKKeyUp: [_list frkMove:-1]; return YES;
        case FRKKeyDown: [_list frkMove:1]; return YES;
        case FRKKeySelect: [self frkSelect:item]; return YES;
        case FRKKeyPlayPause: return [self frkPlayPause:item];
        default: return NO;
    }
}

@end
