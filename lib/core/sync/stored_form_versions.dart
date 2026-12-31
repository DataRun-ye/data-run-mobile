/// The session's stored form versions as the sync's bookkeeping knows them
/// (SyncMetadataRepository.formVersionsBehind): the step that stores them,
/// and the format they are stored in.
abstract final class StoredFormVersions {
  /// The sync step that stores them: the forms' (DataFormTemplateDatasource).
  static const storedBy = 'formTemplates';

  /// The format they are stored in, recorded when they are: 1, as an app up
  /// to 6.1.3 stored them, without a scanned-code field's `scan`; 2, with it.
  /// Versions in an older format are fetched again once. They are stored as
  /// FormTemplateVersionsReader reads them, so what it does not read is lost.
  /// Storing them whole (datarun-work#67) would let a reader change re-read
  /// them on the phone, with no fetch.
  static const format = 2;
}
