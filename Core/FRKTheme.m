// Theme, metrics, fonts, colours.

#import "FRKit.h"

// ---- colour math for the generated themes ----

static CGFloat Luminance(UIColor *c) {      // WCAG relative luminance
    CGFloat v[3] = {0, 0, 0}, a;
    [c getRed:&v[0] green:&v[1] blue:&v[2] alpha:&a];
    for (int i = 0; i < 3; i++) v[i] = v[i] <= 0.03928 ? v[i] / 12.92 : pow((v[i] + 0.055) / 1.055, 2.4);
    return 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2];
}

static CGFloat Contrast(UIColor *a, UIColor *b) {
    CGFloat x = Luminance(a), y = Luminance(b);
    return (MAX(x, y) + 0.05) / (MIN(x, y) + 0.05);
}

static UIColor *Mix(UIColor *a, UIColor *b, CGFloat f) {     // f = share of b
    CGFloat p[3] = {0, 0, 0}, q[3] = {0, 0, 0}, alpha;
    [a getRed:&p[0] green:&p[1] blue:&p[2] alpha:&alpha];
    [b getRed:&q[0] green:&q[1] blue:&q[2] alpha:&alpha];
    return [UIColor colorWithRed:p[0] + (q[0] - p[0]) * f green:p[1] + (q[1] - p[1]) * f
                            blue:p[2] + (q[2] - p[2]) * f alpha:1];
}

// Mixes white into c until it stands out from `on` by at least this contrast ratio.
static UIColor *Lift(UIColor *c, UIColor *on, CGFloat ratio) {
    UIColor *r = c;
    for (int i = 1; i <= 20 && Contrast(r, on) < ratio; i++) r = Mix(c, [UIColor whiteColor], i * 0.05);
    return r;
}

static FRKTheme *gTheme;

@implementation FRKTheme

+ (FRKTheme *)shared {
    if (!gTheme) gTheme = [FRKTheme jellyfinTheme];
    return gTheme;
}

+ (void)use:(FRKTheme *)theme { gTheme = theme ?: [FRKTheme jellyfinTheme]; }

- (instancetype)init {
    if ((self = [super init])) {
        _background = FRKRGB(0x101014);
        _card = FRKRGB(0x23232b);
        _cardFocused = FRKRGB(0x3a3a46);
        _accent = _accentText = FRKRGB(0x00a4dc);
        _text = _rowText = _focusText = [UIColor whiteColor];
        _secondary = _focusSecondary = FRKRGB(0xd0d0d8);
        _dim = FRKRGB(0x9a9aa6);
        _border = FRKRGB(0x3a3a46);
        _danger = FRKRGB(0xc23a3a);
        _dangerText = FRKRGB(0xff6b6b);
        _iconTile = _card;
        _iconGlyph = _accent;
        _focusStyle = FRKFocusFill;
        _regularFontName = @"HelveticaNeue";
        _mediumFontName = @"HelveticaNeue-Medium";
        _lightFontName = @"HelveticaNeue-Light";
        _designHeight = 720;
    }
    return self;
}

- (UIColor *)bar { return _bar ?: _accent; }

+ (instancetype)jellyfinTheme { return [[self alloc] init]; }      // its colours are the initial values above

+ (instancetype)settingsTheme {
    // Stock Settings: black, white text, focus = dark fill + white outline (FRKStyleFocus). Components that
    // fill the focused item with the accent (keyboard, dialogs) get a dark grey, which is close to that.
    FRKTheme *t = [[self alloc] init];
    t.background = [UIColor blackColor];
    t.card = FRKRGB(0x1c1c1e);
    t.cardFocused = FRKRGB(0x2c2c2e);
    t.border = FRKRGB(0x3a3a3c);
    t.accent = FRKRGB(0x3a3a3c);
    t.bar = FRKRGB(0xa0a0a4);
    t.accentText = [UIColor whiteColor];
    t.rowText = FRKRGB(0xd8d8d8);
    t.secondary = FRKRGB(0x9a9a9a);
    t.focusSecondary = FRKRGB(0xc8c8c8);
    t.dim = FRKRGB(0x8e8e93);
    t.iconTile = FRKRGB(0x262626);
    t.iconGlyph = FRKRGB(0x0c0c0c);
    t.focusStyle = FRKFocusOutline;
    return t;
}

// The part of both generators that follows from the accent, once the surfaces are set.
- (void)deriveFromAccent:(UIColor *)accent darkText:(UIColor *)dark minWhiteContrast:(CGFloat)minWhite {
    _accent = Lift(accent, _card, 1.5);             // a very dark accent would vanish next to the cards
    _accentText = Lift(accent, _background, 7);
    UIColor *white = [UIColor whiteColor];
    CGFloat w = Contrast(white, _accent);
    BOOL useWhite = minWhite > 0 ? w >= minWhite : w * 1.05 >= Contrast(dark, _accent);    // near tie: white
    _focusText = useWhite ? white : dark;
    _focusSecondary = useWhite ? _secondary : Mix(dark, _accent, 0.2);
    _iconTile = _card;
    _iconGlyph = _accentText;
}

+ (instancetype)themeWithAccent:(UIColor *)accent {
    FRKTheme *t = [[self alloc] init];
    t.background = FRKRGB(0x0d0f14);
    t.card = FRKRGB(0x1f232d);
    t.cardFocused = t.border = FRKRGB(0x353b49);
    t.secondary = FRKRGB(0xd0d4dc);
    t.dim = FRKRGB(0x9aa0ad);
    // SendspinTV has white text on its green (2.6:1); switch to dark text only for accents brighter than that
    [t deriveFromAccent:accent darkText:t.background minWhiteContrast:2.5];
    return t;
}

+ (instancetype)tintedThemeWithAccent:(UIColor *)accent {
    FRKTheme *t = [[self alloc] init];
    CGFloat h = 0, s = 0, b = 0, a = 0;
    [accent getHue:&h saturation:&s brightness:&b alpha:&a];
    // brightness and saturation measured from WireGuardTV; a grey accent gives grey surfaces
    UIColor *(^shade)(CGFloat, CGFloat) = ^(CGFloat sat, CGFloat bright) {
        return [UIColor colorWithHue:h saturation:MIN(1, s * sat) brightness:bright alpha:1];
    };
    t.background = shade(1.0, 0.10);
    t.card = shade(0.9, 0.28);
    t.cardFocused = t.border = shade(0.8, 0.40);
    t.secondary = FRKRGB(0xd6d6d6);
    t.dim = FRKRGB(0xb8b8b8);
    [t deriveFromAccent:accent darkText:shade(1.0, 0.12) minWhiteContrast:0];
    return t;
}

- (void)useSettingsLook { [FRKTheme use:[FRKTheme settingsTheme]]; }

@end

CGSize FRKScreenSize(void) {
    static CGSize size; static dispatch_once_t once;
    dispatch_once(&once, ^{
        Class w = BRC(BRWindow);
        if (w) size = [w interfaceFrame].size;
        if (size.width < 100 || size.height < 100) size = [UIScreen mainScreen].bounds.size;
        FRKLog(@"interface %.0fx%.0f screen scale %.1f", size.width, size.height, [UIScreen mainScreen].scale);
    });
    return size;
}

CGFloat FRKP(CGFloat v) { return floor(v * FRKScreenSize().height / [FRKTheme shared].designHeight + 0.5); }

UIFont *FRKFont(CGFloat s) {
    return [UIFont fontWithName:[FRKTheme shared].regularFontName size:FRKP(s)] ?: [UIFont systemFontOfSize:FRKP(s)];
}
UIFont *FRKBoldFont(CGFloat s) {
    return [UIFont fontWithName:[FRKTheme shared].mediumFontName size:FRKP(s)] ?: [UIFont boldSystemFontOfSize:FRKP(s)];
}
UIFont *FRKLightFont(CGFloat s) {
    return [UIFont fontWithName:[FRKTheme shared].lightFontName size:FRKP(s)] ?: FRKFont(s);
}

UIColor *FRKRGB(uint32_t hex) {
    return [UIColor colorWithRed:((hex >> 16) & 0xff) / 255.0 green:((hex >> 8) & 0xff) / 255.0
                            blue:(hex & 0xff) / 255.0 alpha:1];
}

UILabel *FRKLabel(UIFont *font, UIColor *color, NSInteger lines) {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectZero];
    l.font = font; l.textColor = color; l.numberOfLines = lines;
    l.backgroundColor = [UIColor clearColor];
    l.lineBreakMode = NSLineBreakByTruncatingTail;
    return l;
}

void FRKStyleFocus(UIView *v, BOOL on) {
    FRKTheme *t = [FRKTheme shared];
    BOOL outline = t.focusStyle == FRKFocusOutline;
    UIColor *fill = outline ? FRKRGB(0x262626) : t.accent;
    v.layer.backgroundColor = (on ? fill : [UIColor clearColor]).CGColor;
    v.layer.borderColor = [UIColor whiteColor].CGColor;
    v.layer.borderWidth = on && outline ? MAX(1, FRKP(1.5)) : 0;
    v.layer.cornerRadius = outline ? FRKP(2) : FRKP(6);
    v.layer.shadowColor = [UIColor whiteColor].CGColor;
    v.layer.shadowRadius = FRKP(6);
    v.layer.shadowOpacity = on && outline ? 0.45f : 0;
    v.layer.shadowOffset = CGSizeZero;
}

CAShapeLayer *FRKGlyphLayer(CGRect frame, UIBezierPath *unitPath) {
    // unitPath is drawn in a 100 x 100 box; scale it into frame, centered, aspect fit
    CGFloat s = MIN(frame.size.width, frame.size.height) / 100.0;
    CGAffineTransform tr = CGAffineTransformMakeTranslation((frame.size.width - 100 * s) / 2, (frame.size.height - 100 * s) / 2);
    tr = CGAffineTransformScale(tr, s, s);
    UIBezierPath *path = [unitPath copy];
    [path applyTransform:tr];
    CAShapeLayer *l = [CAShapeLayer layer];
    l.frame = frame;
    l.path = path.CGPath;
    return l;
}
