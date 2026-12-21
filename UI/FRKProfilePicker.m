// FRKProfilePicker: profile tiles in a row, with avatars and an Add tile.

#import "FRKit.h"

UIImage *FRKAvatarImage(NSString *name, NSInteger color, CGSize px, CGFloat radius) {
    static NSCache *cache; static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [[NSCache alloc] init]; });
    NSString *key = [NSString stringWithFormat:@"%@|%ld|%.0fx%.0f|%.0f", name, (long)color, px.width, px.height, radius];
    UIImage *hit = [cache objectForKey:key];
    if (hit) return hit;

    // Saturated, dark enough for white text.
    static const uint32_t palette[FRKAvatarColorCount] = { 0xe50914, 0x0071eb, 0x2a9d48, 0xf5a623, 0x8e44ad, 0x00a4dc,
                                                          0xd35400, 0x16a085, 0xc0392b, 0x2c3e9f, 0x7f8c2a, 0xb03a7c };
    uint32_t base = palette[(NSUInteger)MAX(0, color) % FRKAvatarColorCount];

    UIGraphicsBeginImageContextWithOptions(px, NO, 1);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGRect r = CGRectMake(0, 0, px.width, px.height);
    [[UIBezierPath bezierPathWithRoundedRect:r cornerRadius:radius] addClip];
    // A soft top-to-bottom shade so the flat colour has some depth.
    CGFloat cr = ((base >> 16) & 0xff) / 255.0, cg = ((base >> 8) & 0xff) / 255.0, cb = (base & 0xff) / 255.0;
    CGFloat comps[] = { MIN(1, cr * 1.15 + 0.05), MIN(1, cg * 1.15 + 0.05), MIN(1, cb * 1.15 + 0.05), 1,
                        cr * 0.65, cg * 0.65, cb * 0.65, 1 };
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGGradientRef grad = CGGradientCreateWithColorComponents(cs, comps, NULL, 2);
    CGContextDrawLinearGradient(ctx, grad, CGPointZero, CGPointMake(0, px.height), 0);
    CGGradientRelease(grad); CGColorSpaceRelease(cs);

    NSString *initial = name.length ? [[name substringToIndex:[name rangeOfComposedCharacterSequenceAtIndex:0].length] uppercaseString] : @"?";
    UIFont *font = [UIFont fontWithName:[FRKTheme shared].mediumFontName size:floor(px.height * 0.48)] ?: [UIFont boldSystemFontOfSize:floor(px.height * 0.48)];
    NSDictionary *attrs = @{NSFontAttributeName: font, NSForegroundColorAttributeName: [UIColor whiteColor]};
    CGSize ts = [initial sizeWithAttributes:attrs];
    [initial drawAtPoint:CGPointMake((px.width - ts.width) / 2, (px.height - ts.height) / 2) withAttributes:attrs];
    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    if (img) [cache setObject:img forKey:key];
    return img;
}

CALayer *FRKLockBadge(CGFloat size) {
    CALayer *badge = [CALayer layer];
    badge.frame = CGRectMake(0, 0, size, size);
    badge.cornerRadius = size / 2;
    badge.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.75].CGColor;
    CGFloat bw = size * 0.44, bh = size * 0.32, bx = (size - bw) / 2, by = size * 0.47;
    CAShapeLayer *body = [CAShapeLayer layer];
    body.path = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(bx, by, bw, bh) cornerRadius:size * 0.05].CGPath;
    body.fillColor = [UIColor whiteColor].CGColor;
    [badge addSublayer:body];
    CGFloat sw = bw * 0.62, sx = (size - sw) / 2, top = size * 0.2;
    UIBezierPath *shackle = [UIBezierPath bezierPath];
    [shackle moveToPoint:CGPointMake(sx, by)];
    [shackle addLineToPoint:CGPointMake(sx, top + sw / 2)];
    [shackle addArcWithCenter:CGPointMake(size / 2, top + sw / 2) radius:sw / 2 startAngle:M_PI endAngle:0 clockwise:YES];
    [shackle addLineToPoint:CGPointMake(sx + sw, by)];
    CAShapeLayer *arc = [CAShapeLayer layer];
    arc.path = shackle.CGPath;
    arc.fillColor = nil;
    arc.strokeColor = [UIColor whiteColor].CGColor;
    arc.lineWidth = MAX(1.5, size * 0.08);
    [badge addSublayer:arc];
    return badge;
}

@implementation FRKProfile
+ (instancetype)profileWithKey:(NSString *)key name:(NSString *)name detail:(NSString *)detail {
    FRKProfile *p = [[self alloc] init];
    p.key = key; p.name = name; p.detail = detail;
    return p;
}
@end

// ---- tile --------------------------------------------------------------------
@implementation FRKProfileTile {
    UIView *_frame;
    UIImageView *_image;
    UILabel *_name, *_detail;
    BOOL _add;
}

+ (CGFloat)frkSide { return FRKP(176); }
+ (CGSize)frkSize { return CGSizeMake(FRKP(210), [self frkSide] + FRKP(84)); }

- (instancetype)initWithProfile:(FRKProfile *)profile addTitle:(NSString *)title addDetail:(NSString *)detail {
    CGSize s = [FRKProfileTile frkSize];
    if ((self = [super initWithFrame:CGRectMake(0, 0, s.width, s.height)])) {
        FRKTheme *t = [FRKTheme shared];
        _frkProfile = profile;
        _add = profile == nil;
        CGFloat side = [FRKProfileTile frkSide], radius = FRKP(10);
        _frame = [[UIView alloc] initWithFrame:CGRectMake((s.width - side) / 2, 0, side, side)];
        _frame.layer.cornerRadius = radius;
        _frame.layer.borderColor = t.focusText.CGColor;
        [self addSubview:_frame];
        _image = [[UIImageView alloc] initWithFrame:_frame.bounds];
        _image.contentMode = UIViewContentModeScaleToFill;
        [_frame addSubview:_image];

        _name = FRKLabel(FRKFont(22), FRKColorDim, 1);
        _name.textAlignment = NSTextAlignmentCenter;
        _name.frame = CGRectMake(0, side + FRKP(16), s.width, FRKP(28));
        [self addSubview:_name];
        _detail = FRKLabel(FRKFont(15), [FRKColorDim colorWithAlphaComponent:0.7], 1);
        _detail.textAlignment = NSTextAlignmentCenter;
        _detail.frame = CGRectMake(0, side + FRKP(46), s.width, FRKP(20));
        [self addSubview:_detail];

        if (profile) {
            CGSize px = _frame.bounds.size;
            _image.image = FRKAvatarImage(profile.name, profile.colorIndex, px, radius);
            if (profile.imageURL) {
                // The drawn avatar stays until the picture arrives.
                UIImage *fallback = _image.image;
                [FRKImages load:profile.imageURL into:_image size:px radius:radius];
                if (!_image.image) _image.image = fallback;
            }
            _name.text = profile.name ?: @"";
            _detail.text = profile.detail ?: @"";
            if (profile.alert) { _detail.textColor = t.accentText; _frame.alpha = 0.55; }
            if (profile.locked) {
                CGFloat b = FRKP(38);
                CALayer *lock = FRKLockBadge(b);
                lock.position = CGPointMake(side - b / 2 - FRKP(8), side - b / 2 - FRKP(8));
                [_frame.layer addSublayer:lock];
            }
        } else {
            // Add: an outlined square with a plus.
            _frame.layer.borderWidth = FRKP(2);
            _frame.layer.borderColor = t.border.CGColor;
            CGFloat len = side * 0.36, th = FRKP(6);
            for (int i = 0; i < 2; i++) {
                UIView *bar = [[UIView alloc] initWithFrame:i ? CGRectMake(0, 0, th, len) : CGRectMake(0, 0, len, th)];
                bar.backgroundColor = FRKColorDim;
                bar.layer.cornerRadius = th / 2;
                bar.center = CGPointMake(side / 2, side / 2);
                bar.tag = 7;
                [_frame addSubview:bar];
            }
            _name.text = title ?: @"Add Profile";
            _detail.text = detail ?: @"";
        }
    }
    return self;
}

- (void)setFrkLit:(BOOL)lit animated:(BOOL)animated {
    FRKTheme *t = [FRKTheme shared];
    void (^apply)(void) = ^{
        CGFloat k = lit ? 1.1 : 1.0;
        self->_frame.transform = CGAffineTransformMakeScale(k, k);
        CGFloat dy = lit ? self->_frame.bounds.size.height * 0.05 : 0;
        self->_name.transform = CGAffineTransformMakeTranslation(0, dy);
        self->_detail.transform = CGAffineTransformMakeTranslation(0, dy);
    };
    if (!_add) {
        _frame.layer.borderWidth = lit ? FRKP(4) : 0;
    } else {
        _frame.layer.borderColor = (lit ? t.focusText : t.border).CGColor;
        _frame.layer.borderWidth = lit ? FRKP(4) : FRKP(2);
        for (UIView *v in _frame.subviews) if (v.tag == 7) v.backgroundColor = lit ? FRKColorText : FRKColorDim;
    }
    _name.textColor = lit ? FRKColorText : FRKColorDim;
    if (lit) [self.superview bringSubviewToFront:self];
    if (animated) [UIView animateWithDuration:0.15 delay:0 options:UIViewAnimationOptionBeginFromCurrentState
                                   animations:apply completion:nil];
    else apply();
}

@end

// ---- picker ------------------------------------------------------------------
@implementation FRKProfilePicker {
    UILabel *_logo, *_heading, *_hint;
    UIView *_strip;
    NSMutableArray *_tiles;
    NSInteger _focus;
    NSUInteger _profileCount;
}

- (instancetype)init {
    if ((self = [super init])) {
        _frkShowsAddTile = YES;
        _frkAddTitle = @"Add Profile";
        _frkHeading = @"Who's watching?";
        _frkHint = @"Select: Open      Play/Pause: Manage profile      Menu: Back";
    }
    return self;
}

- (void)frkBuild {
    [super frkBuild];
    CGSize s = self.frkRoot.bounds.size;
    _logo = FRKLabel(FRKLightFont(30), FRKColorDim, 1);
    _logo.text = _frkLogoText;
    _logo.frame = CGRectMake(FRKP(60), FRKP(34), FRKP(300), FRKP(40));
    [self.frkRoot addSubview:_logo];
    _heading = FRKLabel(FRKLightFont(46), FRKColorText, 1);
    _heading.textAlignment = NSTextAlignmentCenter;
    _heading.frame = CGRectMake(0, FRKP(150), s.width, FRKP(60));
    [self.frkRoot addSubview:_heading];
    _strip = [[UIView alloc] initWithFrame:CGRectMake(0, FRKP(260), s.width, [FRKProfileTile frkSize].height + FRKP(30))];
    [self.frkRoot addSubview:_strip];
    _hint = FRKLabel(FRKFont(16), FRKColorDim, 1);
    _hint.textAlignment = NSTextAlignmentCenter;
    _hint.frame = CGRectMake(0, s.height - FRKP(80), s.width, FRKP(22));
    [self.frkRoot addSubview:_hint];
    _tiles = [NSMutableArray array];
}

- (void)setFrkLogoText:(NSString *)text { _frkLogoText = [text copy]; _logo.text = text; }

- (void)frkAppear:(BOOL)first { [self frkReload]; [super frkAppear:first]; }

- (FRKProfile *)frkFocusedProfile {
    return _focus >= 0 && _focus < (NSInteger)_tiles.count ? [_tiles[_focus] frkProfile] : nil;
}

- (NSArray *)frkProfiles { return _frkProfilesBlock ? _frkProfilesBlock() : @[]; }

- (void)frkReload {
    if (!_strip) return;
    NSArray *profiles = [self frkProfiles] ?: @[];
    _profileCount = profiles.count;
    for (UIView *t in _tiles) [t removeFromSuperview];
    [_tiles removeAllObjects];
    for (FRKProfile *p in profiles) [_tiles addObject:[[FRKProfileTile alloc] initWithProfile:p addTitle:nil addDetail:nil]];
    if (_frkShowsAddTile || !_tiles.count)
        [_tiles addObject:[[FRKProfileTile alloc] initWithProfile:nil addTitle:_frkAddTitle addDetail:_frkAddDetail]];

    _heading.text = profiles.count ? _frkHeading : (_frkEmptyHeading ?: _frkHeading);
    _hint.text = profiles.count ? _frkHint : (_frkEmptyHint ?: _frkHint);

    CGSize ts = [FRKProfileTile frkSize];
    CGFloat gap = FRKP(28), total = _tiles.count * ts.width + (_tiles.count - 1) * gap;
    CGFloat x = MAX(FRKP(60), (_strip.bounds.size.width - total) / 2);
    _focus = (NSInteger)_tiles.count - 1;
    BOOL found = NO;
    for (NSUInteger i = 0; i < _tiles.count; i++) {
        FRKProfileTile *t = _tiles[i];
        t.frame = CGRectMake(x, FRKP(14), ts.width, ts.height);
        [_strip addSubview:t];
        x += ts.width + gap;
        NSString *k = t.frkProfile ? t.frkProfile.key : @"+";
        if ([k isEqualToString:_frkFocusKey]) { _focus = i; found = YES; }
    }
    if (!found && profiles.count) _focus = 0;
    [self frkFocus:NO];
}

- (void)frkFocus:(BOOL)animated {
    if (!_tiles.count) return;
    // Wider than the screen: slide the row so the focused tile stays in view.
    FRKProfileTile *cur = _tiles[_focus];
    _frkFocusKey = cur.frkProfile ? cur.frkProfile.key : @"+";
    CGFloat w = self.frkRoot.bounds.size.width, shift = 0;
    CGFloat first = CGRectGetMinX([_tiles[0] frame]), last = CGRectGetMaxX([_tiles.lastObject frame]);
    if (last - first > w - FRKP(120)) {
        shift = w / 2 - CGRectGetMidX(cur.frame);
        shift = MIN(shift, FRKP(60) - first);
        shift = MAX(shift, w - FRKP(60) - last);
    }
    void (^move)(void) = ^{ self->_strip.transform = CGAffineTransformMakeTranslation(shift, 0); };
    if (animated) [UIView animateWithDuration:0.2 delay:0 options:UIViewAnimationOptionBeginFromCurrentState animations:move completion:nil];
    else move();
    for (NSUInteger i = 0; i < _tiles.count; i++) [_tiles[i] setFrkLit:(NSInteger)i == _focus animated:animated];
}

- (void)frkChoose:(FRKProfile *)profile { if (_frkOnChoose) _frkOnChoose(self, profile); }
- (void)frkAdd { if (_frkOnAdd) _frkOnAdd(self); }
- (void)frkManage:(FRKProfile *)profile { if (_frkOnManage) _frkOnManage(self, profile); }

- (BOOL)frkKey:(FRKKey)key repeat:(BOOL)isRepeat {
    if ([super frkKey:key repeat:isRepeat]) return YES;      // a frkOnKey block gets first say
    if (!_tiles.count) return NO;
    FRKProfile *cur = self.frkFocusedProfile;
    switch (key) {
        case FRKKeyLeft: if (_focus > 0) { _focus--; [self frkFocus:YES]; } return YES;
        case FRKKeyRight: if (_focus + 1 < (NSInteger)_tiles.count) { _focus++; [self frkFocus:YES]; } return YES;
        case FRKKeySelect: if (cur) [self frkChoose:cur]; else [self frkAdd]; return YES;
        case FRKKeyPlayPause: if (cur) [self frkManage:cur]; return YES;
        case FRKKeyMenu: return NO;                          // back
        default: return YES;
    }
}

@end
