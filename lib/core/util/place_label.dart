/// A place as the app names it in plain text (the exports, the sort, the
/// search, the logs): its code, when it has one, then its name, «0412
/// الاسم». A place without a name, or not on the phone, by its [id]: its
/// code never stands alone, which a spreadsheet would read as a number and
/// drop its leading zeros. On a screen a place shows its name first, its
/// code after it, smaller (`PlaceLabel`).
String placeLabelOf({String? code, String? name, required String id}) {
  final shown = placeNameOf(name: name, id: id);
  return code == null || code.isEmpty ? shown : '$code $shown';
}

/// A place's name as shown: its [name], or its [id] when it has none on
/// the phone.
String placeNameOf({String? name, required String id}) =>
    name == null || name.trim().isEmpty ? id : name;

/// A place in a line of text a screen shows (a title's context, a
/// tooltip): its name, then its code, as `PlaceLabel` orders them.
String placeShownOf({required String name, String? code}) =>
    code == null || code.isEmpty ? name : '$name $code';

/// A place as a screen reader says it: "name, code", as `PlaceLabel`
/// shows it.
String placeSpokenOf({required String name, String? code}) =>
    code == null || code.isEmpty ? name : '$name, $code';
