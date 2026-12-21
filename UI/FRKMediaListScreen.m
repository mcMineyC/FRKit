// FRKMediaListScreen: backdrop, artwork and details beside compact rows.

#import "FRKit.h"

@implementation FRKMediaListScreen {
    UIImageView *_backdrop, *_art;
    UILabel *_name, *_meta, *_body;
    NSDictionary *_pending;
}

- (instancetype)init {
    if ((self = [super init])) { _frkSideWidth = FRKP(430); _frkBackdropDim = 0.86; }
    return self;
}

- (instancetype)initWithTitle:(NSString *)title {
    if ((self = [super initWithTitle:title])) { _frkSideWidth = FRKP(430); _frkBackdropDim = 0.86; }
    return self;
}

- (UIImageView *)frkBackdropView { return _backdrop; }
- (UIImageView *)frkArtView { return _art; }
- (UILabel *)frkInfoTitle { return _name; }
- (UILabel *)frkInfoMeta { return _meta; }
- (UILabel *)frkInfoBody { return _body; }

// ---- layout ----
- (CGRect)frkTitleFrame {
    return CGRectMake(FRKP(60), FRKP(34), self.frkRoot.bounds.size.width - FRKP(120), FRKP(44));
}
- (UIFont *)frkTitleFont { return FRKLightFont(34); }
- (NSTextAlignment)frkTitleAlignment { return NSTextAlignmentLeft; }
- (CGRect)frkListFrame {
    CGSize s = self.frkRoot.bounds.size;
    return CGRectMake(FRKP(60) + _frkSideWidth + FRKP(50), FRKP(104), s.width - _frkSideWidth - FRKP(170), s.height - FRKP(140));
}
- (CGRect)frkFooterFrame { return CGRectZero; }
- (FRKList *)frkMakeList:(CGRect)frame { return [[FRKRows alloc] initWithFrame:frame]; }

- (void)frkBuildBackground {
    _backdrop = [[UIImageView alloc] initWithFrame:self.frkRoot.bounds];
    _backdrop.contentMode = UIViewContentModeScaleAspectFill;
    _backdrop.clipsToBounds = YES;
    [self.frkRoot addSubview:_backdrop];
    UIView *dim = [[UIView alloc] initWithFrame:self.frkRoot.bounds];
    dim.backgroundColor = [FRKColorBG colorWithAlphaComponent:_frkBackdropDim];
    [self.frkRoot addSubview:dim];
    if (_frkBackdropURL) [FRKImages load:_frkBackdropURL into:_backdrop];
}

- (void)frkBuildSide {
    _art = [[UIImageView alloc] initWithFrame:CGRectZero];
    _art.contentMode = UIViewContentModeScaleAspectFill;
    _art.clipsToBounds = YES;
    _art.backgroundColor = FRKColorCard;
    _art.layer.cornerRadius = FRKP(4);
    _art.hidden = YES;
    [self.frkRoot addSubview:_art];
    _name = FRKLabel(FRKBoldFont(22), FRKColorText, 2);
    [self.frkRoot addSubview:_name];
    _meta = FRKLabel(FRKFont(17), FRKColorDim, 2);
    [self.frkRoot addSubview:_meta];
    _body = FRKLabel(FRKFont(17), FRKRGB(0xc8c8d0), 0);
    [self.frkRoot addSubview:_body];
    if (_pending) [self frkShowPending];
}

- (void)setFrkBackdropURL:(NSURL *)url {
    _frkBackdropURL = url;
    if (_backdrop && url) [FRKImages load:url into:_backdrop];
}

// ---- details ----
- (void)frkSetPending:(NSURL *)artURL size:(CGSize)size title:(NSString *)title meta:(NSString *)meta body:(NSString *)body {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(frkShowPending) object:nil];
    NSMutableDictionary *d = [NSMutableDictionary dictionary];
    if (artURL) d[@"art"] = artURL;
    d[@"size"] = [NSValue valueWithCGSize:size];
    d[@"title"] = title ?: @""; d[@"meta"] = meta ?: @""; d[@"body"] = body ?: @"";
    _pending = d;
}

- (void)frkShowArt:(NSURL *)artURL size:(CGSize)size title:(NSString *)title meta:(NSString *)meta body:(NSString *)body {
    [self frkSetPending:artURL size:size title:title meta:meta body:body];
    if (_art) [self frkShowPending];         // otherwise frkBuildSide shows it
}

- (void)frkShowArtSoon:(NSURL *)artURL size:(CGSize)size title:(NSString *)title meta:(NSString *)meta body:(NSString *)body {
    [self frkSetPending:artURL size:size title:title meta:meta body:body];
    if (_art) [self performSelector:@selector(frkShowPending) withObject:nil afterDelay:0.15];
}

- (void)frkDisappear:(BOOL)final {
    if (final) [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(frkShowPending) object:nil];
    [super frkDisappear:final];
}

- (void)frkShowPending {
    NSDictionary *d = _pending;
    if (!d || !_art) return;
    _pending = nil;
    CGFloat x = FRKP(60), y = FRKP(110), w = _frkSideWidth;
    CGSize as = [d[@"size"] CGSizeValue];
    _art.hidden = as.width <= 0 || as.height <= 0;
    _art.frame = CGRectMake(x, y, as.width, as.height);
    if (d[@"art"]) [FRKImages load:d[@"art"] into:_art]; else _art.image = nil;
    if (!_art.hidden) y += as.height + FRKP(18);
    _name.text = d[@"title"];
    CGFloat nh = [d[@"title"] length] ? [_name sizeThatFits:CGSizeMake(w, FRKP(60))].height : 0;
    _name.frame = CGRectMake(x, y, w, nh); if (nh) y += nh + FRKP(6);
    _meta.text = d[@"meta"];
    CGFloat mh = [d[@"meta"] length] ? [_meta sizeThatFits:CGSizeMake(w, FRKP(48))].height : 0;
    _meta.frame = CGRectMake(x, y, w, mh); if (mh) y += mh + FRKP(8);
    _body.text = d[@"body"];
    CGFloat maxH = self.frkRoot.bounds.size.height - y - FRKP(40);
    CGFloat bh = MIN(maxH, [_body sizeThatFits:CGSizeMake(w, CGFLOAT_MAX)].height);
    _body.frame = CGRectMake(x, y, w, MAX(0, bh));
}

@end
