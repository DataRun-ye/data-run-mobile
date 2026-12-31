enum RepeatRowEditResult {
  saved,
  savedAndAddAnother,
  discarded,

  /// «حذف الصف», its opener's confirm, if any, said yes: the opener deletes
  /// the row, as its own delete does ([editRepeatRow]'s `onDelete`).
  deleted,
}
