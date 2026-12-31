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
