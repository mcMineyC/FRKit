// FRKList: the list widget behind every FRKit list (FRKRows, FRKMenu, FRKListScreen and its subclasses).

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

// Default metrics measured on the stock Settings > General screen (1080p screenshot / 1.5 = 720p design
// points): rows 53 apart, text 31 in from the left, ">" 35 in from the right.

#define ROW_TEXT      ([FRKTheme shared].rowText)
#define ROW_VALUE     ([FRKTheme shared].secondary)

@implementation FRKListItem
+ (instancetype)header:(NSString *)title value:(NSString *)value {
    FRKListItem *i = [[self alloc] init];
    i.title = title ?: @""; i.value = value ?: @""; i.header = YES; i.key = [@"header:" stringByAppendingString:i.title];
    return i;
}
+ (instancetype)note:(NSString *)title {
    FRKListItem *i = [[self alloc] init];
    i.title = title ?: @""; i.value = @""; i.inert = YES; i.key = [@"note:" stringByAppendingString:i.title];
    return i;
}
+ (instancetype)key:(NSString *)key title:(NSString *)title value:(NSString *)value action:(void (^)(void))action {
    FRKListItem *i = [[self alloc] init];
    i.key = key; i.title = title ?: @""; i.value = value ?: @""; i.action = action;
    return i;
}
- (instancetype)withChevron { _chevron = YES; return self; }
- (BOOL)focusable { return !_header && !_inert; }
@end

@implementation FRKList {
    UIView *_content, *_highlight;
    NSMutableArray *_views;       // one UIView per item
    NSMutableArray *_tops;        // NSNumber y of each item
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.clipsToBounds = YES;
        _frkRowHeight = FRKP(53); _frkHeaderHeight = FRKP(50);
        _frkTextInset = FRKP(31); _frkPadding = FRKP(10); _frkValueWidth = 0.5;
        _frkTitleFont = FRKFont(25); _frkValueFont = FRKFont(19);
        _frkHighlightInsets = UIEdgeInsetsMake(-FRKP(1.5), FRKP(4), -FRKP(1.5), FRKP(4));
        _content = [[UIView alloc] initWithFrame:self.bounds];
        [self addSubview:_content];
        _highlight = [[UIView alloc] initWithFrame:CGRectZero];
        FRKStyleFocus(_highlight, YES);
        _highlight.hidden = YES;
        [_content addSubview:_highlight];
        _views = [NSMutableArray array];
        _tops = [NSMutableArray array];
        _frkIndex = -1;
    }
    return self;
}

- (FRKListItem *)frkFocusedItem { return _frkIndex >= 0 && _frkIndex < (NSInteger)_frkItems.count ? _frkItems[_frkIndex] : nil; }

- (void)setFrkItems:(NSArray *)items {
    NSString *keep = self.frkFocusedItem.key;
    NSInteger oldIndex = _frkIndex;
    _frkItems = [items copy] ?: @[];
    for (UIView *v in _views) [v removeFromSuperview];
    [_views removeAllObjects];
    [_tops removeAllObjects];
    CGFloat w = self.bounds.size.width, y = _frkPadding, inset = _frkTextInset;
    for (FRKListItem *item in _frkItems) {
        CGFloat h = item.header ? _frkHeaderHeight : _frkRowHeight;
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
        UIFont *vf = item.header ? FRKFont(15) : _frkValueFont;
        CGFloat vw = value.length ? MIN(w * _frkValueWidth, [value sizeWithAttributes:@{NSFontAttributeName: vf}].width + FRKP(4)) : 0;
        UILabel *t = FRKLabel(item.header ? FRKBoldFont(15) : _frkTitleFont, item.header || item.inert ? FRKColorDim : ROW_TEXT, 1);
        t.text = item.header ? item.title.uppercaseString : item.title;
        t.tag = 1;
        CGFloat ty = item.header ? h - FRKP(28) : 0, th = item.header ? FRKP(24) : h;
        t.frame = CGRectMake(inset, ty, MAX(0, right - inset - vw - (vw ? FRKP(12) : 0)), th);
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
    _content.frame = CGRectMake(0, _content.frame.origin.y, w, MAX(y + _frkPadding, self.bounds.size.height));
    _highlight.layer.zPosition = -1;
    // focus: same key if it is still there, else the nearest focusable row to the old position
    _frkIndex = -1;
    for (NSUInteger i = 0; keep && i < _frkItems.count; i++)
        if ([[_frkItems[i] key] isEqualToString:keep] && [_frkItems[i] focusable]) { _frkIndex = i; break; }
    if (_frkIndex < 0) _frkIndex = [self nearestFocusable:oldIndex];
    [self layoutFocus:NO];
}

- (NSInteger)nearestFocusable:(NSInteger)index {
    NSInteger n = _frkItems.count, start = MAX(0, MIN(index, n - 1));
    for (NSInteger d = 0; d < n; d++) {
        if (start + d < n && [_frkItems[start + d] focusable]) return start + d;
        if (start - d >= 0 && [_frkItems[start - d] focusable]) return start - d;
    }
    return -1;
}

- (void)setFrkIndex:(NSInteger)index {
    if (!_frkItems.count) { _frkIndex = index; return; }    // applied when the items arrive
    [self frkFocusIndex:index animated:NO];
}

- (void)frkFocusIndex:(NSInteger)index animated:(BOOL)animated {
    NSInteger i = [self nearestFocusable:index];
    if (i < 0) return;
    BOOL changed = i != _frkIndex;
    _frkIndex = i;
    [self layoutFocus:animated];
    if (changed && _frkOnFocus) _frkOnFocus(self, self.frkFocusedItem);
}

- (BOOL)frkMove:(NSInteger)delta {
    NSInteger i = _frkIndex;
    while (YES) {
        i += delta;
        if (i < 0 || i >= (NSInteger)_frkItems.count) return NO;
        if ([_frkItems[i] focusable]) break;
    }
    _frkIndex = i;
    [self layoutFocus:YES];
    if (_frkOnFocus) _frkOnFocus(self, self.frkFocusedItem);
    return YES;
}

- (void)frkFocusKey:(NSString *)key {
    for (NSUInteger i = 0; i < _frkItems.count; i++)
        if ([[_frkItems[i] key] isEqualToString:key] && [_frkItems[i] focusable]) { [self frkFocusIndex:i animated:NO]; return; }
}

- (void)layoutFocus:(BOOL)animated {
    _highlight.hidden = _frkIndex < 0;
    FRKTheme *theme = [FRKTheme shared];
    for (NSUInteger i = 0; i < _views.count; i++) {
        FRKListItem *item = _frkItems[i];
        BOOL on = (NSInteger)i == _frkIndex;
        UIView *row = _views[i];
        UILabel *t = (UILabel *)[row viewWithTag:1], *v = (UILabel *)[row viewWithTag:2];
        if (!item.header && !item.inert) t.textColor = on ? theme.focusText : ROW_TEXT;
        if (!item.header) v.textColor = on ? theme.focusSecondary : ROW_VALUE;
        for (CALayer *l in row.layer.sublayers)
            if ([l.name isEqualToString:@"chevron"]) ((CAShapeLayer *)l).strokeColor = (on ? theme.focusText : ROW_VALUE).CGColor;
    }
    if (_frkIndex < 0) return;
    CGFloat y = [_tops[_frkIndex] doubleValue], h = self.bounds.size.height, total = _content.frame.size.height;
    CGFloat off = -_content.frame.origin.y, rowH = _frkRowHeight;
    // keep one row of context above and below the focus; show a section header above its first row
    CGFloat above = _frkIndex > 0 && [_frkItems[_frkIndex - 1] header] ? _frkHeaderHeight + _frkPadding : rowH;
    if (y - above < off) off = y - above;
    if (y + 2 * rowH > off + h) off = y + 2 * rowH - h;
    off = MAX(0, MIN(off, MAX(0, total - h)));
    UIEdgeInsets in = _frkHighlightInsets;
    void (^apply)(void) = ^{
        self->_content.frame = CGRectMake(0, -off, self.bounds.size.width, total);
        self->_highlight.frame = CGRectMake(in.left, y + in.top, self.bounds.size.width - in.left - in.right, rowH - in.top - in.bottom);
    };
    if (animated) [UIView animateWithDuration:0.12 delay:0 options:UIViewAnimationOptionBeginFromCurrentState animations:apply completion:nil];
    else apply();
}

@end
