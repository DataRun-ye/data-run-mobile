/// What the scan flow's edit surfaces hold that they have not applied: a
/// way out asks first while they do (`UnsavedInputGuard`), and closes at
/// once when they do not.
library;

/// Whether the row sheet's count box holds a count «حفظ» has not applied
/// (design T2): its text, [typed], is not the row's count, [stored].
///
/// A count typed as stored is not: «حفظ» reads " 50 " and "050" as 50, as
/// it reads every count (`typedCountProblem`), and would change nothing.
/// Anything else is: another number, whether the count field takes it or
/// not (0 where the field needs 1 or more, which «حفظ» would refuse with
/// its message); the box cleared of a stored count, which «حفظ» refuses
/// too; text that is no number. An empty box on a row with no count holds
/// nothing.
bool countUnsaved({required int? stored, required String typed}) {
  final text = typed.trim();
  if (text.isEmpty) return stored != null;
  final count = int.tryParse(text);
  return count == null || count != stored;
}

/// Whether typed entry holds input it has not given (design 1.5): a box
/// whose text in [typed] is not what it opened with in [opened] (empty, or
/// the bale number the camera read, R4b; a box missing from [opened]
/// opened empty).
///
/// Every box counts, whether the level chosen shows it or not: a net's
/// boxes typed before «بندل» was chosen would go too. The level chosen is
/// not input: one tap chooses it again.
bool boxesUnsaved<B>(
        {required Map<B, String> opened, required Map<B, String> typed}) =>
    typed.entries.any((box) => box.value != (opened[box.key] ?? ''));
