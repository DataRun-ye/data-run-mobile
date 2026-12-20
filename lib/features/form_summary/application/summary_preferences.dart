import 'package:shared_preferences/shared_preferences.dart';

/// What a person set on a form's summary, kept on this phone per form in
/// the app's preference storage: it holds after the app is closed.
class SummaryPreferences {
  const SummaryPreferences(this._prefs);

  final SharedPreferences _prefs;

  static String _key(String formId, String name) =>
      'form_summary.$formId.$name';

  /// The group column's width, as the person dragged it; null fits the
  /// column to its labels.
  double? groupWidth(String formId) =>
      _prefs.getDouble(_key(formId, 'groupWidth'));

  Future<void> setGroupWidth(String formId, double? width) => width == null
      ? _prefs.remove(_key(formId, 'groupWidth'))
      : _prefs.setDouble(_key(formId, 'groupWidth'), width);
}
