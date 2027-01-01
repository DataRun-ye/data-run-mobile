import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:datarunmobile/features/scanned_code/presentation/symbols_in_frame.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scanned_code/scanned_code.dart';

/// Which symbols the frame holds (scan-flow design 2.2, rules across
/// states): those whose centre is inside it, and a bale's other barcode
/// outside it when the frame holds only one. The pictures and views are
/// chosen so each frame's place in the picture is worked out by hand in the
/// group's comment; the symbols are placed against those numbers.
void main() {
  group('the centre decides', () {
    // A 360 x 640 view of a 1080 x 1920 picture: 3 px a dp, no crop. The
    // frame (16, 200) 328 x 150 dp is x 48..1032, y 600..1050 px.
    const phone = (
      view: Size(360, 640),
      frame: Rect.fromLTWH(16, 200, 328, 150),
      fit: BoxFit.cover,
    );
    const picture = Size(1080, 1920);

    for (final (what, centre, held) in [
      ('just inside the top', const Offset(540, 600.5), true),
      ('just outside the top', const Offset(540, 599.5), false),
      ('just inside the bottom', const Offset(540, 1049.5), true),
      ('just outside the bottom', const Offset(540, 1050.5), false),
      ('just inside the left', const Offset(48.5, 825), true),
      ('just outside the left', const Offset(47.5, 825), false),
      ('just inside the right', const Offset(1031.5, 825), true),
      ('just outside the right', const Offset(1032.5, 825), false),
    ]) {
      test('a net\'s centre $what: ${held ? 'held' : 'not held'}', () {
        final net =
            _net('n', Rect.fromCenter(center: centre, width: 60, height: 60));
        expect(_held([net], picture, phone), held ? ['n'] : isEmpty);
      });
    }

    test(
        'a barcode longer and taller than the frame, its centre inside: '
        'held, its bars out of the frame on every side', () {
      final strip = _net('long', const Rect.fromLTRB(0, 500, 1080, 1150));
      expect(_held([strip], picture, phone), ['long']);
    });

    test(
        'a barcode turned upright (printed sideways), longer than the '
        'frame is tall, its centre inside: held', () {
      final upright = _net('upright', const Rect.fromLTRB(520, 300, 560, 1350));
      expect(_held([upright], picture, phone), ['upright']);
    });

    test('a barcode turned 45 degrees: its centre decides, not its corners',
        () {
      List<Offset> diamond(Offset c) => [
            c + const Offset(0, -200),
            c + const Offset(200, 0),
            c + const Offset(0, 200),
            c + const Offset(-200, 0),
          ];
      final inside = _seen('in', null, diamond(const Offset(540, 1000)));
      final outside = _seen('out', null, diamond(const Offset(540, 1100)));
      expect(_held([inside, outside], picture, phone), ['in']);
    });

    test('a pile of nets: only those whose centre is in the frame', () {
      final pile = [
        for (final (id, y) in [
          ('above', 450.0),
          ('a', 700.0),
          ('b', 950.0),
          ('below', 1200.0)
        ])
          _net(id,
              Rect.fromCenter(center: Offset(540, y), width: 200, height: 200)),
      ];
      expect(_held(pile, picture, phone), ['a', 'b']);
    });

    test(
        'a symbol the camera could not place is kept, for the session to '
        'judge as before', () {
      final unplaced = _seen('unplaced', null, const []);
      final outside = _net(
          'out',
          Rect.fromCenter(
              center: const Offset(540, 300), width: 60, height: 60));
      expect(_held([unplaced, outside], picture, phone), ['unplaced']);
    });

    test('no picture size, or no frame laid out yet: every symbol is kept', () {
      final outside = _net(
          'out',
          Rect.fromCenter(
              center: const Offset(540, 300), width: 60, height: 60));
      expect(_held([outside], Size.zero, phone), ['out']);
      expect(
          symbolsInFrame([outside], picture: picture, frame: null)
              .map((symbol) => symbol.rawValue),
          ['out']);
    });
  });

  group('the preview\'s crop', () {
    test(
        'the continuous screen\'s band, 360 x 224 dp: the picture, 640 dp '
        'tall at 3 px a dp, is cropped 208 dp above and below; the frame '
        '(16, 12) 328 x 150 dp is y 660..1110 px', () {
      const band = (
        view: Size(360, 224),
        frame: Rect.fromLTWH(16, 12, 328, 150),
        fit: BoxFit.cover,
      );
      const picture = Size(1080, 1920);
      final symbols = [
        for (final (id, y) in [
          ('hidden above the band', 300.0),
          ('just above the frame', 659.5),
          ('just inside the top', 660.5),
          ('just inside the bottom', 1109.5),
          ('just below the frame', 1110.5),
          ('hidden below the band', 1700.0),
        ])
          _net(id,
              Rect.fromCenter(center: Offset(540, y), width: 60, height: 60)),
      ];
      expect(_held(symbols, picture, band),
          ['just inside the top', 'just inside the bottom']);
    });

    test(
        'a wide view, 540 x 800 dp: 2 px a dp, cropped 80 dp above; the '
        'frame (16, 245) 508 x 150 dp is x 32..1048, y 650..950 px, 300 px '
        'of the picture tall', () {
      const wide = (
        view: Size(540, 800),
        frame: Rect.fromLTWH(16, 245, 508, 150),
        fit: BoxFit.cover,
      );
      const picture = Size(1080, 1920);
      final symbols = [
        for (final (id, centre) in [
          ('above', const Offset(540, 649.5)),
          ('top', const Offset(540, 650.5)),
          ('bottom', const Offset(540, 949.5)),
          ('below', const Offset(540, 950.5)),
          ('left', const Offset(32.5, 800)),
          ('off left', const Offset(31.5, 800)),
        ])
          _net(id, Rect.fromCenter(center: centre, width: 20, height: 20)),
      ];
      expect(_held(symbols, picture, wide), ['top', 'bottom', 'left']);
    });

    test(
        'a device held sideways: a 640 x 360 dp view of the 1920 x 1080 '
        'picture, 3 px a dp; the frame (16, 100) 608 x 150 dp is '
        'x 48..1872, y 300..750 px', () {
      const sideways = (
        view: Size(640, 360),
        frame: Rect.fromLTWH(16, 100, 608, 150),
        fit: BoxFit.cover,
      );
      final picture = pictureAsShown(
          const Size(1080, 1920), DeviceOrientation.landscapeLeft);
      expect(picture, const Size(1920, 1080));
      final symbols = [
        for (final (id, centre) in [
          ('above', const Offset(960, 299.5)),
          ('top', const Offset(960, 300.5)),
          ('end', const Offset(1871.5, 525)),
          ('past the end', const Offset(1872.5, 525)),
        ])
          _net(id, Rect.fromCenter(center: centre, width: 20, height: 20)),
      ];
      expect(_held(symbols, picture, sideways), ['top', 'end']);
    });

    test(
        'the picture as the view shows it: turned only with the device held '
        'sideways, as mobile_scanner\'s own overlay turns it', () {
      const size = Size(1080, 1920);
      for (final (orientation, shown) in [
        (DeviceOrientation.portraitUp, size),
        (DeviceOrientation.portraitDown, size),
        (DeviceOrientation.landscapeLeft, const Size(1920, 1080)),
        (DeviceOrientation.landscapeRight, const Size(1920, 1080)),
      ]) {
        expect(pictureAsShown(size, orientation), shown,
            reason: '$orientation');
      }
    });
  });

  group('a bale\'s other barcode, outside the frame', () {
    // The phone of the first group: the frame is x 48..1032, y 600..1050 px.
    const phone = (
      view: Size(360, 640),
      frame: Rect.fromLTWH(16, 200, 328, 150),
      fit: BoxFit.cover,
    );
    const picture = Size(1080, 1920);

    /// A bale's content barcode, 900 px long, centred at [y].
    SeenSymbol content(String id, double y, {double x = 540}) => _seen(
        id,
        BaleHalf.content,
        _box(Rect.fromCenter(center: Offset(x, y), width: 900, height: 80)));

    /// A bale's number barcode, 500 px long, centred at [y].
    SeenSymbol number(String id, double y, {double x = 540}) => _seen(
        id,
        BaleHalf.number,
        _box(Rect.fromCenter(center: Offset(x, y), width: 500, height: 80)));

    test(
        'held close: the content in the frame, its number under it, '
        'outside: both', () {
      expect(
          _held([content('content', 825), number('number', 1150)], picture,
              phone),
          ['content', 'number']);
    });

    test('the number in the frame, its content above it, outside: both', () {
      expect(
          _held(
              [content('content', 450), number('number', 700)], picture, phone),
          ['content', 'number']);
    });

    test(
        'the other barcode just within the longer one\'s length (900 px) '
        'of the one in the frame: taken', () {
      expect(
          _held([content('content', 825), number('number', 825 + 899.5)],
              picture, phone),
          ['content', 'number']);
    });

    test(
        'just beyond it: not taken, the label is incomplete; so a bale\'s '
        'number out of view is never made up from the next bale\'s, a '
        'label away', () {
      expect(
          _held([content('content', 825), number('number', 825 + 900.5)],
              picture, phone),
          ['content']);
    });

    test('two bales\' numbers outside: the nearer one, whatever the order', () {
      final near = number('own', 1150);
      final far = number('other', 450);
      expect(_held([far, content('content', 825), near], picture, phone),
          ['content', 'own']);
      expect(_held([near, content('content', 825), far], picture, phone),
          ['own', 'content']);
    });

    test(
        'two bale labels side by side, far: each label\'s two barcodes in '
        'the frame, nothing taken from outside', () {
      final left = [
        content('content a', 700, x: 300),
        number('number a', 950, x: 300)
      ];
      final right = [
        content('content b', 700, x: 800),
        number('number b', 950, x: 800)
      ];
      final under = number('under', 1200);
      expect(_held([...left, ...right, under], picture, phone),
          ['content a', 'number a', 'content b', 'number b']);
    });

    test('a barcode of the same half outside is no partner', () {
      expect(
          _held([content('content', 825), content('other content', 1150)],
              picture, phone),
          ['content']);
    });

    test('the frame holds both halves: nothing more is taken', () {
      expect(
          _held([
            content('content', 700),
            number('number', 950),
            number('other', 1200)
          ], picture, phone),
          ['content', 'number']);
    });

    test('the frame holds a half and a net: nothing more is taken', () {
      final net = _net(
          'net',
          Rect.fromCenter(
              center: const Offset(540, 950), width: 60, height: 60));
      expect(
          _held([content('content', 700), net, number('number', 1200)], picture,
              phone),
          ['content', 'net']);
    });

    test('the frame holds a net alone: a bale\'s barcodes outside stay out',
        () {
      final net = _net(
          'net',
          Rect.fromCenter(
              center: const Offset(540, 825), width: 60, height: 60));
      expect(
          _held([net, content('content', 450), number('number', 1150)], picture,
              phone),
          ['net']);
    });

    test('the frame holds nothing: nothing is taken', () {
      expect(
          _held([content('content', 450), number('number', 1250)], picture,
              phone),
          isEmpty);
    });

    test(
        'on a wide view, the worst case: the frame 300 px of the picture '
        'tall, a bale held close, its content across the picture, its '
        'number under the frame: both', () {
      const wide = (
        view: Size(540, 800),
        frame: Rect.fromLTWH(16, 245, 508, 150),
        fit: BoxFit.cover,
      );
      final across = _seen('content', BaleHalf.content,
          _box(const Rect.fromLTRB(0, 760, 1080, 840)));
      expect(_held([across, number('number', 1050)], picture, wide),
          ['content', 'number']);
    });
  });
}

/// A symbol with its half and its corners, its raw value [id]: the
/// function only passes symbols through, so any value names it.
SeenSymbol _seen(String id, BaleHalf? half, List<Offset> corners) => (
      symbol: ScannedSymbol(Symbology.code128, id),
      half: half,
      corners: corners
    );

/// A net's DataMatrix, or any symbol that is no half of a bale's label.
SeenSymbol _net(String id, Rect box) => _seen(id, null, _box(box));

/// [box]'s corners, clockwise from the top left, as ML Kit gives them.
List<Offset> _box(Rect box) =>
    [box.topLeft, box.topRight, box.bottomRight, box.bottomLeft];

List<String> _held(List<SeenSymbol> seen, Size picture, FrameInView frame) => [
      for (final symbol in symbolsInFrame(seen, picture: picture, frame: frame))
        symbol.rawValue,
    ];
