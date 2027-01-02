/// The sync's long steps run on the screen's isolate (mapping an answer,
/// building drift's batches): done in one piece, a supervisor's assignments
/// step (2,516 places, 14,679 grants) stalled the screen up to 58-86 ms on
/// a laptop (test/data/assignment_sync_at_scale_test.dart; 1e33c91b, three
/// runs, first and unchanged syncs). Done in slices of [syncSliceSize]
/// items, with the screen let draw between them, it stalled it at most
/// 27-33 ms then, in the same time (9-10 ms on the first sync, 1-4 ms
/// unchanged, measured again for review C1).
library;

/// Items mapped, or rows handed to the database, between two chances for the
/// screen to draw.
const int syncSliceSize = 500;

/// Lets the screen's isolate run what waits (a frame, a timer) before the
/// next slice: a zero-length timer, since a microtask would not let them.
Future<void> yieldToScreen() => Future<void>.delayed(Duration.zero);
