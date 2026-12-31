/// What of a scanned row's sheet scrolls with its details, in a sheet
/// whose room is [room] dp high, its parts as high as given: [count], the
/// count's field with its helper line (0 for a row without one);
/// [actions], «حذف الصف» and «حفظ» with their padding; [header], the
/// headline with «إغلاق» and its padding.
///
/// The count keeps its room first, then the actions, then the header: the
/// actions stay under the details where the count and they fit in the
/// room, else they follow the count in the details, a scroll away; the
/// header stays over the details where the three fit, else it scrolls with
/// them. A part that fits exactly stays.
({bool actions, bool header}) rowSheetScrolling(
  double room, {
  required double count,
  required double actions,
  required double header,
}) =>
    (actions: count + actions > room, header: count + actions + header > room);
