/// The ITN labels' symbols as the camera returns them (the engine spike's
/// inputs): a bale's two GS1-128 strips, and a net's GS1 DataMatrix.
library;

const gs = '\x1D';

/// A bale's number strip, `(00)` alone.
const baleNumberStrip = ']C100069733253918768274';

/// The same bale's content strip: `(02)`, `(11)`, `(10)` and `(37)` 50.
const baleContentStrip =
    ']C1020697332539187711251200' '10YE522545$gs' '3750';

/// Another bale's number strip.
const otherBaleNumberStrip = ']C100069733253918768281';

/// A net's DataMatrix.
const netSymbol =
    '${gs}0106973325391877' '11251200' '10YE522545$gs' '21032561AD7';

/// The bale's normalized code.
const baleCode =
    '(00)069733253918768274(02)06973325391877(10)YE522545(11)251200(37)50';

/// The net's normalized code.
const netCode = '(01)06973325391877(10)YE522545(11)251200(21)032561AD7';

/// The product both carry.
const itnGtin = '06973325391877';
