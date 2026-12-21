/// A place as the app names it everywhere (the pickers, the summary, the
/// records table, the exports): its code, when it has one, then its name,
/// «0412 الاسم». A place without a name, or not on the phone, by its [id]:
/// its code never stands alone, which a spreadsheet would read as a number
/// and drop its leading zeros.
String placeLabelOf({String? code, String? name, required String id}) {
  final shown = name == null || name.trim().isEmpty ? id : name;
  return code == null || code.isEmpty ? shown : '$code $shown';
}
