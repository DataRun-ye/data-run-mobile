import 'package:datarunmobile/core/exception/failure_snapshot.dart';
import 'package:datarunmobile/core/exception/final_refusal.dart';
import 'package:datarunmobile/core/form/element_template/field_template.entity.dart';
import 'package:datarunmobile/data/form_template_repository.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/value_type.dart';

/// The codes a record held at each scanned-code field when the form opened
/// it, once the server holds a copy of it: they are not new to the server,
/// whose upload checks only what is new (data-run-api's ScannedCodeCheck: a
/// value its stored copy holds at the same field, in any row, is not judged
/// again). The phone judges them no more (StoredCodeValidator); a code
/// entered or changed since is judged, and every code of a record never
/// sent.
///
/// Values are kept per field, never per row, as the server compares them: a
/// row's `_id` can change between two copies of a record.
final class SentCodes {
  const SentCodes._(this._byField);

  /// The codes [record] holds in [form], its version, when the server holds
  /// a copy of it: it answered once that it does (`isToUpdate`, never
  /// cleared), or the record is synced. A record sent and edited since
  /// counts too: the server compares with its copy, the phone with what the
  /// record held when opened. The two differ by codes stored after the last
  /// send that the phone never judged against their field's settings: a raw
  /// scan an app up to 6.1.x stored, and a code this app took while its copy
  /// of the form version lacked those settings (stored in an older format,
  /// before the sync fetched it again). The upload judges them.
  ///
  /// None, so every code is judged, when the record's last send was refused
  /// for a code ([FinalRefusal.scannedCodeRefused]): a code it held is not
  /// the server's, and its field is to show why. The server names only the
  /// first code it refuses, by field and row, never by value, so no held
  /// code counts as the server's until a send succeeds.
  factory SentCodes.ofRecord(FormTemplateRepository form, DataInstance record) {
    final sent = (record.isToUpdate || record.syncState.isSynced) &&
        !_lastSendRefusedACode(record);
    return sent ? SentCodes.of(form, record.formData) : none;
  }

  /// The codes [formData] holds at each scanned-code field of [form].
  factory SentCodes.of(
      FormTemplateRepository form, Map<String, Object?>? formData) {
    if (formData == null) return none;
    final byField = <String, Set<String>>{};
    for (final template in form.template.fields) {
      if (template is! FieldTemplate ||
          template.type != ValueType.ScannedCode) {
        continue;
      }
      final keys = _keysOf(template);
      if (keys == null) continue;
      final values = <String>{};
      _valuesAt(formData, keys, 0, values);
      if (values.isNotEmpty) byField[keys.join('.')] = values;
    }
    return byField.isEmpty ? none : SentCodes._(byField);
  }

  /// None: a record the server holds no copy of, or no record.
  static const none = SentCodes._({});

  final Map<String, Set<String>> _byField;

  /// The codes [field] held, in any row.
  Set<String> at(FieldTemplate field) =>
      _byField[_keysOf(field)?.join('.')] ?? const {};

  /// Whether [record]'s last send was refused for a scanned code: its last
  /// failure, kept until the next send, is E4130.
  static bool _lastSendRefusedACode(DataInstance record) =>
      FinalRefusal.codeOf(
          FailureSnapshot.tryDecode(record.lastSyncMessage)?.serverFailure) ==
      FinalRefusal.scannedCodeRefused;

  /// The keys that lead to [field]'s values in form data: its path's
  /// sections by name, then its own name, as the server reads them.
  static List<String>? _keysOf(FieldTemplate field) {
    final name = field.name;
    if (name == null) return null;
    final path = field.path;
    final keys = path == null || path.isEmpty ? [name] : path.split('.');
    keys[keys.length - 1] = name;
    return keys;
  }

  /// What [node] holds at [keys] from [key], every row of a repeat, into
  /// [values].
  static void _valuesAt(
      Object? node, List<String> keys, int key, Set<String> values) {
    if (node == null) return;
    if (key == keys.length) {
      if (node is String && node.isNotEmpty) values.add(node);
    } else if (node is List) {
      for (final row in node) {
        _valuesAt(row, keys, key, values);
      }
    } else if (node is Map) {
      _valuesAt(node[keys[key]], keys, key + 1, values);
    }
  }
}
