import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Lets a screen that reloads after each write to the records do so only
/// while it shows. A screen under another, such as a records table under
/// the form it opened, would otherwise reload at each save made there; it
/// reloads once when it shows again instead.
///
/// "Shows" is the ticker mode of the screen's route: off while an opaque
/// route covers it.
mixin ReloadWhenShown<T extends StatefulWidget> on State<T> {
  ValueListenable<TickerModeData>? _tickerMode;
  VoidCallback? _pending;

  /// Whether the screen shows now.
  bool get isShown => _tickerMode?.value.enabled ?? true;

  /// Runs [reload] now while the screen shows; else keeps it, the latest
  /// only, and runs it once when the screen shows again.
  void reloadWhenShown(VoidCallback reload) {
    if (isShown) {
      _pending = null;
      reload();
    } else {
      _pending = reload;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _listenToTickerMode();
  }

  @override
  void activate() {
    super.activate();
    _listenToTickerMode();
  }

  @override
  void dispose() {
    _tickerMode?.removeListener(_tickerModeChanged);
    _pending = null;
    super.dispose();
  }

  void _listenToTickerMode() {
    final tickerMode = TickerMode.getValuesNotifier(context);
    if (identical(tickerMode, _tickerMode)) return;
    _tickerMode?.removeListener(_tickerModeChanged);
    _tickerMode = tickerMode..addListener(_tickerModeChanged);
  }

  void _tickerModeChanged() {
    final pending = _pending;
    if (pending == null || !isShown || !mounted) return;
    _pending = null;
    pending();
  }
}
