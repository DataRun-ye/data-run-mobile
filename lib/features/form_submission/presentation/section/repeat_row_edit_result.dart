enum RepeatRowEditResult {
  saved,
  savedAndAddAnother,
  discarded,

  /// «حذف الصف»: the opener deletes the row, as its own delete does
  /// ([editRepeatRow]'s `onDelete`).
  deleted,
}
