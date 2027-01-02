import 'dart:async';

import 'package:flutter/foundation.dart';

/// Texts that take a lookup (an option's label, a team's name), each read
/// once and kept, for a table's rows as a screen reader says them
/// ([LazyTable.rowSemanticsLabel]): a row's label is built with the row,
/// and a lookup arrives later. It notifies once, after the lookups that
/// arrive together.
class LookedUpTexts extends ChangeNotifier {
  final _texts = <Object, String>{};
  final _reading = <Object>{};

  /// Counts [forget]s: a lookup started before one is dropped.
  int _generation = 0;
  bool _notifying = false;
  bool _disposed = false;

  /// The text of [key], once [read] has given it; null until then. [read]
  /// runs once a key; a failed lookup reads as empty.
  String? textOf(Object key, Future<String> Function() read) {
    final text = _texts[key];
    if (text != null || !_reading.add(key)) return text;
    final generation = _generation;
    void keep(String text) {
      if (_disposed || generation != _generation) return;
      _reading.remove(key);
      _texts[key] = text;
      _notifySoon();
    }

    read().then(keep, onError: (Object _) => keep(''));
    return null;
  }

  /// Every text is read again when next asked: what the lookups read has
  /// changed (a sync run stored the options and names again).
  void forget() {
    _generation++;
    _texts.clear();
    _reading.clear();
  }

  void _notifySoon() {
    if (_notifying) return;
    _notifying = true;
    scheduleMicrotask(() {
      _notifying = false;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
