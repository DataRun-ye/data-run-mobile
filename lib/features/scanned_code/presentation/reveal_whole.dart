import 'dart:math' as math;

/// The scroll that brings a part into view whole, from the scroll at
/// [pixels]: [top] is the scroll that puts the part's top at the view's
/// top, [foot] the one that puts its foot at the view's foot. Where the
/// part is in view whole, the scroll as it is; where it is below, its foot
/// at the view's foot; where above, its top at the view's top; where it
/// is taller than the view ([foot] past [top]), its top at the view's top.
/// The caller keeps it within the scroll's extent.
double revealWhole(double pixels,
        {required double top, required double foot}) =>
    math.min(math.max(pixels, foot), top);
