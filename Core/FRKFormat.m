// Small formatting helpers shared by the components (and handy for apps).

#import "FRKit.h"

NSString *FRKString(id v) {
    if ([v isKindOfClass:[NSString class]]) return v;
    if ([v respondsToSelector:@selector(stringValue)]) return [v stringValue];
    return @"";
}

NSString *FRKClockString(double seconds) {
    if (!isfinite(seconds) || seconds < 0) seconds = 0;
    long t = (long)seconds, h = t / 3600, m = (t % 3600) / 60, s = t % 60;
    return h ? [NSString stringWithFormat:@"%ld:%02ld:%02ld", h, m, s] : [NSString stringWithFormat:@"%ld:%02ld", m, s];
}

NSString *FRKDurationString(double seconds) {
    long m = isfinite(seconds) ? lround(seconds / 60.0) : 0;
    if (m < 60) return [NSString stringWithFormat:@"%ldm", MAX(m, 1L)];
    return [NSString stringWithFormat:@"%ldh %ldm", m / 60, m % 60];
}
