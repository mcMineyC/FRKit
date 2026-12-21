// FRKList: sectioned list with the theme's focus, and FRKListScreen, the stock Settings layout.

#import "FRKit.h"

static CAShapeLayer *ChevronLayer(CGRect frame, UIColor *color) {
    UIBezierPath *p = [UIBezierPath bezierPath];
    [p moveToPoint:CGPointMake(30, 8)];
    [p addLineToPoint:CGPointMake(70, 50)];
    [p addLineToPoint:CGPointMake(30, 92)];
    CAShapeLayer *l = FRKGlyphLayer(frame, p);
    l.fillColor = [UIColor clearColor].CGColor;
    l.strokeColor = color.CGColor;
    l.lineWidth = MAX(1.5, FRKP(2));
    l.lineCap = kCALineCapRound;
    l.lineJoin = kCALineJoinRound;
    return l;
}

// Metrics measured on the stock Settings > General screen (1080p screenshot / 1.5 = 720p design points):
// rows 53 apart, text 31 in from the left, ">" 35 in from the right, title 40 pt light.

#define ROW_TEXT      ([FRKTheme shared].rowText)
#define ROW_VALUE     ([FRKTheme shared].secondary)

@implementation FRKListItem
+ (FRKListItem *)header:(NSString *)title value:(NSString *)value {
    FRKListItem *i = [[FRKListItem alloc] init];
    i.title = title; i.value = value ?: @""; i.header = YES; i.key = [@"header:" stringByAppendingString:title];
    return i;
}
+ (FRKListItem *)note:(NSString *)title {
    FRKListItem *i = [[FRKListItem alloc] init];
    i.title = title; i.value = @""; i.inert = YES; i.key = [@"note:" stringByAppendingString:title];
    return i;
}
+ (FRKListItem *)key:(NSString *)key title:(NSString *)title value:(NSString *)value action:(void (^)(void))action {
    FRKListItem *i = [[FRKListItem alloc] init];
    i.key = key; i.title = title ?: @""; i.value = value ?: @""; i.action = action;
    return i;
}
- (FRKListItem *)withChevron { _chevron = YES; return self; }
- (BOOL)focusable { return !_header && !_inert; }
@end

@implementation FRKList {
    UIView *_content, *_highlight;
    NSMutableArray *_views;       // one UIView per item
    NSMutableArray *_tops;        // NSNumber y of each item
    NSInteger _index;
    CGFloat _rowH, _headH;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.clipsToBounds = YES;
        _rowH = FRKP(53); _headH = FRKP(50);
        _content = [[UIView alloc] initWithFrame:self.bounds];
        [self addSubview:_content];
        _highlight = [[UIView alloc] initWithFrame:CGRectZero];
        FRKStyleFocus(_highlight, YES);
        [_content addSubview:_highlight];
        _views = [NSMutableArray array];
        _tops = [NSMutableArray array];
        _index = -1;
    }
    return self;
}

- (FRKListItem *)frkFocusedItem { return _index >= 0 && _index < (NSInteger)_frkItems.count ? _frkItems[_index] : nil; }

- (void)setFrkItems:(NSArray *)items {
    NSString *keep = self.frkFocusedItem.key;
    NSInteger oldIndex = _index;
    _frkItems = [items copy];
    for (UIView *v in _views) [v removeFromSuperview];
    [_views removeAllObjects];
    [_tops removeAllObjects];
    CGFloat w = self.bounds.size.width, pad = FRKP(10), y = pad, inset = FRKP(31);
    for (FRKListItem *item in _frkItems) {
        CGFloat h = item.header ? _headH : _rowH;
        UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, y, w, h)];
        CGFloat right = w - inset;
        if (item.chevron) {
            CGFloat cw = FRKP(14), ch = FRKP(22);
            CAShapeLayer *chev = ChevronLayer(CGRectMake(w - FRKP(35) - cw / 2, (h - ch) / 2, cw, ch), ROW_VALUE);
            chev.name = @"chevron";
            [row.layer addSublayer:chev];
            right = w - FRKP(35) - cw;
        }
        NSString *value = item.value ?: @"";
        UIFont *vf = item.header ? FRKFont(15) : FRKFont(19);
        CGFloat vw = value.length ? MIN(w * 0.5, [value sizeWithAttributes:@{NSFontAttributeName: vf}].width + FRKP(4)) : 0;
        UILabel *t = FRKLabel(item.header ? FRKBoldFont(15) : FRKFont(25), item.header || item.inert ? FRKColorDim : ROW_TEXT, 1);
        t.text = item.header ? item.title.uppercaseString : item.title;
        t.tag = 1;
        CGFloat ty = item.header ? h - FRKP(28) : 0, th = item.header ? FRKP(24) : h;
        t.frame = CGRectMake(inset, ty, right - inset - vw - (vw ? FRKP(12) : 0), th);
        [row addSubview:t];
        if (vw) {
            UILabel *v = FRKLabel(vf, item.header ? FRKColorDim : ROW_VALUE, 1);
            v.text = value;
            v.textAlignment = NSTextAlignmentRight;
            v.tag = 2;
            v.frame = CGRectMake(right - vw, ty, vw, th);
            [row addSubview:v];
        }
        [_content addSubview:row];
        [_views addObject:row];
        [_tops addObject:@(y)];
        y += h;
    }
    _content.frame = CGRectMake(0, _content.frame.origin.y, w, MAX(y + pad, self.bounds.size.height));
    [_content bringSubviewToFront:_highlight];
    _highlight.layer.zPosition = -1;
    // focus: same key if it is still there, else the nearest focusable row to the old position
    _index = -1;
    for (NSUInteger i = 0; keep && i < _frkItems.count; i++)
        if ([[_frkItems[i] key] isEqualToString:keep] && [_frkItems[i] focusable]) { _index = i; break; }
    if (_index < 0) {
        NSInteger start = MAX(0, MIN(oldIndex, (NSInteger)_frkItems.count - 1));
        for (NSInteger d = 0; d < (NSInteger)_frkItems.count && _index < 0; d++) {
            if (start + d < (NSInteger)_frkItems.count && [_frkItems[start + d] focusable]) _index = start + d;
            else if (start - d >= 0 && [_frkItems[start - d] focusable]) _index = start - d;
        }
    }
    [self layoutFocus:NO];
}

- (void)frkMove:(NSInteger)delta {
    NSInteger i = _index;
    while (YES) {
        i += delta;
        if (i < 0 || i >= (NSInteger)_frkItems.count) return;
        if ([_frkItems[i] focusable]) break;
    }
    _index = i;
    [self layoutFocus:YES];
}

- (void)frkFocusKey:(NSString *)key {
    for (NSUInteger i = 0; i < _frkItems.count; i++)
        if ([[_frkItems[i] key] isEqualToString:key] && [_frkItems[i] focusable]) { _index = i; [self layoutFocus:NO]; return; }
}

- (void)layoutFocus:(BOOL)animated {
    _highlight.hidden = _index < 0;
    for (NSUInteger i = 0; i < _views.count; i++) {
        FRKListItem *item = _frkItems[i];
        BOOL on = (NSInteger)i == _index;
        UIView *row = _views[i];
        UILabel *t = (UILabel *)[row viewWithTag:1], *v = (UILabel *)[row viewWithTag:2];
        if (!item.header && !item.inert) t.textColor = on ? [FRKTheme shared].focusText : ROW_TEXT;
        if (!item.header) v.textColor = on ? [FRKTheme shared].focusSecondary : ROW_VALUE;
        for (CALayer *l in row.layer.sublayers)
            if ([l.name isEqualToString:@"chevron"]) ((CAShapeLayer *)l).strokeColor = (on ? [FRKTheme shared].focusText : ROW_VALUE).CGColor;
    }
    if (_index < 0) return;
    CGFloat y = [_tops[_index] doubleValue], h = self.bounds.size.height, total = _content.frame.size.height;
    CGFloat off = -_content.frame.origin.y, pad = FRKP(10);
    // keep one row of context above and below the focus; show a section header above its first row
    CGFloat above = _index > 0 && [_frkItems[_index - 1] header] ? _headH + pad : _rowH;
    if (y - above < off) off = y - above;
    if (y + 2 * _rowH > off + h) off = y + 2 * _rowH - h;
    off = MAX(0, MIN(off, MAX(0, total - h)));
    void (^apply)(void) = ^{
        self->_content.frame = CGRectMake(0, -off, self.bounds.size.width, total);
        self->_highlight.frame = CGRectMake(FRKP(4), y - FRKP(1.5), self.bounds.size.width - FRKP(8), self->_rowH + FRKP(3));
    };
    if (animated) [UIView animateWithDuration:0.12 delay:0 options:UIViewAnimationOptionBeginFromCurrentState animations:apply completion:nil];
    else apply();
}

@end

// ---- FRKListScreen --------------------------------------------------------------

@implementation FRKListScreen {
    FRKList *_list;
    UILabel *_titleLabel;
}

- (instancetype)initWithTitle:(NSString *)title {
    if ((self = [super init])) _frkTitle = [title copy];
    return self;
}

+ (instancetype)listWithTitle:(NSString *)title items:(NSArray *(^)(void))items {
    FRKListScreen *s = [[self alloc] initWithTitle:title];
    s.frkItemsBlock = items;
    return s;
}

- (void)frkBuild {
    [super frkBuild];       // runs the frkOnBuild block, if any
    CGSize s = self.frkRoot.bounds.size;
    // icon tile: 257 pt rounded square centered at (350, 360), dark glyph, as on the stock screens
    CGFloat tw = FRKP(257);
    UIView *tile = [[UIView alloc] initWithFrame:CGRectMake(FRKP(350) - tw / 2, s.height / 2 - tw / 2, tw, tw)];
    tile.backgroundColor = [FRKTheme shared].iconTile;
    tile.layer.cornerRadius = FRKP(54);
    [self.frkRoot addSubview:tile];
    [self frkBuildTile:tile];

    CGFloat lx = FRKP(672), lw = FRKP(553);
    _titleLabel = FRKLabel(FRKLightFont(40), FRKColorText, 1);
    _titleLabel.textAlignment = NSTextAlignmentCenter;
    _titleLabel.text = _frkTitle;
    _titleLabel.frame = CGRectMake(lx, FRKP(32), lw, FRKP(56));
    [self.frkRoot addSubview:_titleLabel];
    _list = [[FRKList alloc] initWithFrame:CGRectMake(lx, FRKP(84), lw, s.height - FRKP(100))];
    [self.frkRoot addSubview:_list];
}

- (void)frkBuildTile:(UIView *)tile { if (_frkOnBuildTile) _frkOnBuildTile(tile); }

- (FRKList *)frkList { return _list; }

- (void)setFrkTitle:(NSString *)title { _frkTitle = [title copy]; _titleLabel.text = title; }

- (NSArray *)frkItems { return _frkItemsBlock ? _frkItemsBlock() : @[]; }

- (void)frkReload {
    if (!_list) return;
    @try { _list.frkItems = [self frkItems]; } @catch (NSException *e) { FRKLog(@"%@ reload: %@", [self class], e); }
}

- (void)frkAppear:(BOOL)first { [self frkReload]; [super frkAppear:first]; }

- (BOOL)frkKey:(FRKKey)key repeat:(BOOL)isRepeat {
    switch (key) {
        case FRKKeyUp: [_list frkMove:-1]; return YES;
        case FRKKeyDown: [_list frkMove:1]; return YES;
        case FRKKeySelect: {
            FRKListItem *item = _list.frkFocusedItem;
            if (item.action) {
                item.action();
                if ([self frkAlive]) [self frkReload];
            }
            return YES;
        }
        default: return [super frkKey:key repeat:isRepeat];
    }
}

@end
