import 'dart:math' as math;

import 'package:datarunmobile/features/scanned_code/application/scan_session.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scanned_code/scanned_code.dart';

/// A symbol the camera read: which half of a bale's label it is, if it is
/// one ([ScanSession.halfOf]), and its corners in the camera's picture,
/// empty when the camera could not place it.
typedef SeenSymbol = ({
  ScannedSymbol symbol,
  BaleHalf? half,
  List<Offset> corners,
});

/// The view that shows the camera's picture, filled as [fit] says, and the
/// frame drawn in it.
typedef FrameInView = ({Size view, Rect frame, BoxFit fit});

/// The camera's picture, of [size], as the view shows it: turned with the
/// device held sideways, as mobile_scanner's own barcode overlay turns it.
Size pictureAsShown(Size size, DeviceOrientation orientation) =>
    switch (orientation) {
      DeviceOrientation.landscapeLeft ||
      DeviceOrientation.landscapeRight =>
        size.flipped,
      DeviceOrientation.portraitUp || DeviceOrientation.portraitDown => size,
    };

/// The symbols of [seen] that [frame] holds, in their order (scan-flow
/// design 2.2): those whose centre lies inside it, where the view shows
/// the camera's [picture]. A label may stick out of the frame.
///
/// A bale's label is two barcodes one above the other. When the frame
/// holds one of them and nothing else, the nearest barcode of the other
/// half is taken with it from outside the frame, if its centre lies within
/// the longer one's length: one label's two barcodes lie closer than that,
/// and the next bale's label lies at least a label away.
///
/// A symbol the camera could not place is kept, for the session to judge
/// as it always has; so is every symbol while there is no [picture] size
/// or no [frame] laid out yet.
List<ScannedSymbol> symbolsInFrame(
  List<SeenSymbol> seen, {
  required Size picture,
  required FrameInView? frame,
}) {
  if (frame == null || picture.isEmpty) {
    return [for (final symbol in seen) symbol.symbol];
  }
  final share =
      ScanWindowUtils.calculateScanWindowRelativeToTextureInPercentage(
    frame.fit,
    frame.frame,
    textureSize: picture,
    widgetSize: frame.view,
  );
  final window = Rect.fromLTRB(
    share.left * picture.width,
    share.top * picture.height,
    share.right * picture.width,
    share.bottom * picture.height,
  );
  final held = [
    for (final symbol in seen)
      if (symbol.corners.isEmpty || window.contains(_centreOf(symbol))) symbol,
  ];
  if (held case [final aimed] when aimed.half != null) {
    if (aimed.corners.isNotEmpty) {
      final partner = _partnerOf(aimed, seen);
      if (partner != null) {
        return [
          for (final symbol in seen)
            if (identical(symbol, aimed) || identical(symbol, partner))
              symbol.symbol,
        ];
      }
    }
  }
  return [for (final symbol in held) symbol.symbol];
}

/// The barcode of [aimed]'s other half nearest to it, within the longer
/// one's length; null for none.
SeenSymbol? _partnerOf(SeenSymbol aimed, List<SeenSymbol> seen) {
  final centre = _centreOf(aimed);
  SeenSymbol? nearest;
  var nearestDistance = double.infinity;
  for (final other in seen) {
    if (other.half == null ||
        other.half == aimed.half ||
        other.corners.isEmpty) {
      continue;
    }
    final distance = (_centreOf(other) - centre).distance;
    final reach = math.max(_lengthOf(aimed), _lengthOf(other));
    if (distance <= reach && distance < nearestDistance) {
      nearest = other;
      nearestDistance = distance;
    }
  }
  return nearest;
}

Offset _centreOf(SeenSymbol symbol) {
  final corners = symbol.corners;
  var sum = Offset.zero;
  for (final corner in corners) {
    sum += corner;
  }
  return sum / corners.length.toDouble();
}

/// The longest side of [symbol]'s outline: a barcode's length.
double _lengthOf(SeenSymbol symbol) {
  final corners = symbol.corners;
  var longest = 0.0;
  for (var i = 0; i < corners.length; i++) {
    final side = (corners[(i + 1) % corners.length] - corners[i]).distance;
    longest = math.max(longest, side);
  }
  return longest;
}
