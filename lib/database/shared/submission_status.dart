enum InstanceSyncStatus {
  draft, // Newly created or edited submissions; not yet final
  finalized, // Marked final and ready to send
  synced, // Successfully sent to the server
  syncFailed, // Tried to sync but failed
  uploading,

  /// The server refused it for good (`FinalRefusal`): never sent again
  /// unless the user edits it and makes it final again.
  refused;

  /// The order the app shows states in, from not yet sent to sent: a
  /// record's badges, the assignment list's, the summary's.
  static const List<InstanceSyncStatus> displayOrder = [
    draft,
    finalized,
    uploading,
    syncFailed,
    refused,
    synced,
  ];

  static List<InstanceSyncStatus> get filterIcons =>
      [draft, finalized, synced, syncFailed, refused];

  bool get isToSync => toSyncStatuses.contains(this);

  bool get isFilterIcon => filterIcons.contains(this);

  bool get isSynced => synced == this;

  bool get isFinalized => finalized == this;

  bool get isDraft => draft == this;

  bool get isSyncFailed => syncFailed == this;

  bool get isRefused => refused == this;

  static List<InstanceSyncStatus> get toSyncStatuses =>
      [InstanceSyncStatus.finalized, InstanceSyncStatus.syncFailed];

  /// Every state of a record the server does not hold yet: all but [synced].
  static List<InstanceSyncStatus> get notYetSent =>
      values.where((status) => status != synced).toList(growable: false);

  static List<String> get toNames => values.map((v) => v.name).toList();

  static InstanceSyncStatus getValue(String? status) {
    return switch (status?.toLowerCase()) {
      == 'draft' => InstanceSyncStatus.draft,
      == 'finalized' => InstanceSyncStatus.finalized,
      // == 'syncing' => SubmissionStatus.syncing,
      == 'synced' => InstanceSyncStatus.synced,
      == 'syncfailed' => InstanceSyncStatus.syncFailed,
      == 'uploading' => InstanceSyncStatus.uploading,
      == 'refused' => InstanceSyncStatus.refused,
      // TODO: Handle this case.
      String() => throw UnimplementedError(),
      // TODO: Handle this case.
      null => throw UnimplementedError(),
    };
  }
}
