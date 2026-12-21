// FRKRows: a vertical list of text rows with a moving highlight.

#import "FRKit.h"

@implementation FRKRows {
    UIView *_scroller, *_highlight;
    NSMutableArray *_rows;
    CGFloat _rowH;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.clipsToBounds = YES;
        _rowH = FRKP(52);
        _scroller = [[UIView alloc] initWithFrame:self.bounds];
        [self addSubview:_scroller];
        _highlight = [[UIView alloc] initWithFrame:CGRectZero];
        FRKStyleFocus(_highlight, YES);
        [_scroller addSubview:_highlight];
        _rows = [NSMutableArray array];
    }
    return self;
}

- (NSInteger)frkCount { return _rows.count; }

- (void)frkSetTitles:(NSArray *)titles values:(NSArray *)values {
    for (UIView *v in _rows) [v removeFromSuperview];
    [_rows removeAllObjects];
    CGFloat w = self.bounds.size.width;
    for (NSUInteger i = 0; i < titles.count; i++) {
        UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, i * _rowH, w, _rowH)];
        NSString *value = i < values.count ? values[i] : @"";
        CGFloat vw = value.length ? MIN(w * 0.45, [value sizeWithAttributes:@{NSFontAttributeName: FRKFont(20)}].width + FRKP(4)) : 0;
        UILabel *t = FRKLabel(FRKFont(22), FRKColorText, 1);
        t.text = titles[i];
        t.tag = 1;
        t.frame = CGRectMake(FRKP(18), 0, w - FRKP(36) - vw - (vw ? FRKP(12) : 0), _rowH);
        [row addSubview:t];
        if (vw) {
            UILabel *v = FRKLabel(FRKFont(20), FRKColorText, 1);
            v.tag = 2;
            v.text = value; v.textAlignment = NSTextAlignmentRight;
            v.frame = CGRectMake(w - FRKP(18) - vw, 0, vw, _rowH);
            [row addSubview:v];
        }
        [_scroller addSubview:row];
        [_rows addObject:row];
    }
    _highlight.hidden = _rows.count == 0;
    _frkIndex = MAX(0, MIN(_frkIndex, (NSInteger)_rows.count - 1));
    [self frkMove:_frkIndex animated:NO];
}

- (void)frkMove:(NSInteger)index animated:(BOOL)animated {
    if (!_rows.count) return;
    _frkIndex = MAX(0, MIN(index, (NSInteger)_rows.count - 1));
    FRKTheme *theme = [FRKTheme shared];
    for (NSUInteger i = 0; i < _rows.count; i++) {
        BOOL on = (NSInteger)i == _frkIndex;
        ((UILabel *)[_rows[i] viewWithTag:1]).textColor = on ? theme.focusText : theme.rowText;
        ((UILabel *)[_rows[i] viewWithTag:2]).textColor = on ? theme.focusSecondary : theme.secondary;
    }
    CGFloat h = self.bounds.size.height, total = _rows.count * _rowH;
    CGFloat y = _frkIndex * _rowH, off = -_scroller.frame.origin.y;
    if (y < off + _rowH) off = y - _rowH;
    if (y + 2 * _rowH > off + h) off = y + 2 * _rowH - h;
    off = MAX(0, MIN(off, MAX(0, total - h)));
    void (^apply)(void) = ^{
        self->_scroller.frame = CGRectMake(0, -off, self.bounds.size.width, MAX(total, h));
        self->_highlight.frame = CGRectMake(0, y + FRKP(3), self.bounds.size.width, self->_rowH - FRKP(6));
    };
    if (animated) [UIView animateWithDuration:0.12 delay:0 options:UIViewAnimationOptionBeginFromCurrentState animations:apply completion:nil];
    else apply();
}

@end
