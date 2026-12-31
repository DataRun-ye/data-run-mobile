/// A scan of Dart sources for writes of the records table
/// (`data_instances`, drift's `dataInstances`): what the guard in
/// `test/database/record_writes_test.dart` runs over `lib/`, and over its
/// own fixtures.
///
/// It reads the source as text: its comments and its strings are told
/// apart from its code ([_Lexed]), but names are not resolved. What it
/// finds:
/// - drift's statements given the table as first argument (`into`,
///   `update`, `delete`, a batch's `insert…`, `delete…`, `replace…`), or
///   called on the table itself (`insertOne`, `insertReturning`,
///   `update()`, `deleteWhere`, `deleteAll`, …), and drift's managers;
/// - SQL in any string, in any case, adjacent and `+` literals joined,
///   that inserts (`OR …` included), replaces, updates or deletes
///   `data_instances` or a table named at run time;
/// - custom SQL (`custom…(`) that names the table anywhere, unless it is
///   one of the reads a file's reviewed members hold.
///
/// The table is known by its own name, the DAO's `table`, and the names a
/// file gives either: a variable, field, getter or parameter assigned the
/// table or typed `$DataInstancesTable`, a drift `alias` of it, a name of
/// the DAO or of the table's manager. A name another file gives it, or a
/// parameter typed only as a `TableInfo`, is out of its reach.
library;

/// A write of the records table the scan found, or custom SQL on it not
/// reviewed.
class RecordsTableWrite {
  const RecordsTableWrite(this.path, this.line, this.member, this.what);

  final String path;
  final int line;

  /// The declaration it sits in, top-level or a class's member.
  final String? member;
  final String what;

  @override
  String toString() => '$path:$line ($member) $what';
}

/// The writes of the records table in [source], at [path].
///
/// [reviewedReads] are the members of this file whose custom SQL names the
/// table and only reads it. Each must still hold such SQL: a member listed
/// that holds none is reported too, so the list stays what the code is.
///
/// With [recordWriter], [source] is the records DAO: there the record
/// writer (`insertRecord`, `writeRecord`, `deleteRecords`) may write, and
/// `deleteNeverSavedDraft` may delete a record whose data is null; any
/// other statement may only update a record's state, in a member that
/// never names its data, and only the record writer builds a companion
/// that holds data. A companion given data by `copyWith` in another member
/// is out of its reach: a row's `copyWith` reads the same.
List<RecordsTableWrite> scanRecordsTableWrites(
  String path,
  String source, {
  Set<String> reviewedReads = const {},
  bool recordWriter = false,
}) {
  final lexed = _Lexed(source);
  final code = lexed.code;
  final members = lexed.members();
  final found = <RecordsTableWrite>[];

  _Member? memberAt(int offset) {
    for (final member in members) {
      if (member.start <= offset && offset < member.end) return member;
    }
    return null;
  }

  void report(int offset, String what) => found.add(RecordsTableWrite(
      path, _lineOf(source, offset), memberAt(offset)?.name, what));

  final names = _tableNames(code);
  final table = _alternation(names.tables);
  final ref = '(?<![\\w\$.])(?:[\\w\$]+\\s*\\.\\s*)*(?:$table)(?![\\w\$])';

  final writes = <(int, _Kind, String)>[];
  for (final match in RegExp('(?<![\\w\$])(update|into|insert\\w*|delete\\w*'
          '|replace\\w*|upsert\\w*)\\s*\\(\\s*$ref\\s*[,)]')
      .allMatches(code)) {
    writes.add((match.start, _Kind.of(match[1]!), 'drift ${match[1]}(table)'));
  }
  for (final match in RegExp('$ref\\s*\\.\\s*(insert\\w*|update\\w*'
          '|replace\\w*|delete\\w*|upsert\\w*)\\s*\\(')
      .allMatches(code)) {
    writes.add((match.start, _Kind.of(match[1]!), 'drift table.${match[1]}'));
  }
  final managers = _alternation({
    r'managers\s*\.\s*dataInstances',
    ...names.managers,
  });
  for (final match in RegExp('(?<![\\w\$.])(?:[\\w\$]+\\s*\\.\\s*)*'
          '(?:$managers)(?![\\w\$])[^;]*?\\.\\s*(update|create\\w*|bulkCreate'
          '|bulkReplace|replace|delete)\\s*\\(')
      .allMatches(code)) {
    writes.add((match.start, _Kind.of(match[1]!), 'drift manager ${match[1]}'));
  }

  final named = RegExp('(?<![\\w\$])(?:$table)(?![\\w\$])');
  final chains = lexed.chains();
  for (final chain in chains) {
    for (final what in _sqlWrites(chain.text, named)) {
      report(chain.start, what);
    }
  }

  final reviewedFound = <String>{};
  for (final match in RegExp(r'(?<![\w$])custom\w*\s*\(').allMatches(code)) {
    final end = _closing(code, match.end - 1);
    final names = named.hasMatch(code.substring(match.end, end)) ||
        chains.any((chain) =>
            chain.start >= match.end &&
            chain.start < end &&
            RegExp(r'data_instances', caseSensitive: false)
                .hasMatch(chain.text));
    if (!names) continue;
    final member = memberAt(match.start)?.name;
    if (!recordWriter && reviewedReads.contains(member)) {
      reviewedFound.add(member!);
    } else {
      report(match.start, 'custom SQL that names the records table');
    }
  }
  for (final member in reviewedReads.difference(reviewedFound)) {
    found.add(RecordsTableWrite(path, 0, member,
        'a reviewed read that no longer holds custom SQL on the table'));
  }

  if (!recordWriter) {
    for (final (offset, _, what) in writes) {
      report(offset, what);
    }
    return found;
  }

  for (final (offset, kind, what) in writes) {
    final member = memberAt(offset);
    final body = member == null ? '' : code.substring(member.start, member.end);
    final allowed = switch (member?.name) {
      'insertRecord' || 'writeRecord' => true,
      'deleteRecords' => kind == _Kind.delete,
      'deleteNeverSavedDraft' =>
        kind == _Kind.delete && body.contains('formData.isNull()'),
      _ => kind == _Kind.update &&
          !RegExp(r'formData|toCompanion|\.replace\s*\(|Companion\s*\.\s*insert')
              .hasMatch(body),
    };
    if (!allowed) report(offset, '$what outside the record writer');
  }
  for (final match in RegExp(r'(?<![\w$])DataInstancesCompanion\s*'
          r'(?:\.\s*insert\s*)?\(')
      .allMatches(code)) {
    final args = code.substring(match.end, _closing(code, match.end - 1));
    final member = memberAt(match.start)?.name;
    if (RegExp(r'(?<![\w$])formData\s*:').hasMatch(args) &&
        member != 'writeRecord' &&
        member != 'insertRecord') {
      report(match.start, 'a companion holding data outside the record writer');
    }
  }
  return found;
}

enum _Kind {
  insert,
  update,
  delete;

  /// What a drift verb does; `replace…` writes every column, as an insert.
  static _Kind of(String verb) => switch (verb) {
        'into' => insert,
        'update' => update,
        _ when verb.startsWith('delete') => delete,
        _ => insert,
      };
}

/// The SQL writes of the records table in [sql], a string's text with its
/// interpolations and `+` operands marked ([_Chain.text]).
Iterable<String> _sqlWrites(String sql, RegExp table) sync* {
  final verb = RegExp(
      r'\b(?:(update)(?:\s+or\s+\w+)?|(?:insert(?:\s+or\s+\w+)?|replace)\s+into'
      r'|delete\s+from)(?=\s|$|\x01)',
      caseSensitive: false);
  for (final match in verb.allMatches(sql)) {
    final update = match[1] != null;
    final rest = sql.substring(match.end);
    if (RegExp(r'^\s+["`\[]?data_instances\b', caseSensitive: false)
        .hasMatch(rest)) {
      yield 'SQL "${match[0]}" of data_instances';
      continue;
    }
    final named = RegExp(r'^\s*["`\[]?\x01([^\x02]*)\x02(.*)', dotAll: true)
        .firstMatch(rest);
    if (named != null) {
      if (table.hasMatch(named[1]!) ||
          !update ||
          RegExp(r'^\s*["`\]]?\s+set\b', caseSensitive: false)
              .hasMatch(named[2]!)) {
        yield 'SQL "${match[0]}" of a table named at run time';
      }
      continue;
    }
    if (!update && RegExp(r'^\s*$').hasMatch(rest)) {
      yield 'SQL "${match[0]}" of a table named outside the string';
    }
  }
}

/// The names the records table goes by in a file's [code]: its own, the
/// DAO's `table`, and the names the file gives either; and the names it
/// gives the table's manager.
({Set<String> tables, Set<String> managers}) _tableNames(String code) {
  const keywords = {'extends', 'implements', 'with', 'on', 'get', 'set'};
  final tables = {r'dataInstances', r'dataInstancesDao\s*\.\s*table'};
  final managers = <String>{};
  Iterable<String> declared(String pattern) => RegExp(pattern)
      .allMatches(code)
      .map((match) => match[1]!)
      .where((name) => !keywords.contains(name));

  for (final name in declared(r'\$DataInstancesTable\??\s+(?:get\s+)?'
      r'([\w$]+)')) {
    tables.add(RegExp.escape(name));
  }
  for (final name in declared(r'<[^<>;{}()]*\$DataInstancesTable[^<>;{}()]*>'
      r'\??\s+(?:get\s+)?([\w$]+)')) {
    tables.add(RegExp.escape(name));
  }
  for (final name in declared(r'(?<![\w$])DataInstancesDao\??\s+'
      r'(?:get\s+)?([\w$]+)')) {
    tables.add('${RegExp.escape(name)}\\s*\\.\\s*table');
  }
  for (final name in declared(r'\$\$DataInstancesTableTableManager\??\s+'
      r'([\w$]+)')) {
    managers.add(RegExp.escape(name));
  }
  const path = r'(?:[\w$]+\s*\.\s*)*';
  // Assigned, or returned by a getter: run again until no name is new, so
  // a name given another name is found.
  for (var known = 0; known != tables.length + managers.length;) {
    known = tables.length + managers.length;
    final table = '$path(?:${_alternation(tables)})(?![\\w\$.(])';
    for (final pattern in [
      '(?<![\\w\$.])([\\w\$]+)\\s*=(?![=>])\\s*(?:await\\s+)?$table',
      '\\bget\\s+([\\w\$]+)\\s*=>\\s*$table',
      '\\bget\\s+([\\w\$]+)\\s*\\{\\s*return\\s+$table',
      '(?<![\\w\$.])([\\w\$]+)\\s*=\\s*${path}alias\\s*\\(\\s*$table\\s*,',
    ]) {
      for (final name in declared(pattern)) {
        tables.add(RegExp.escape(name));
      }
    }
    for (final pattern in [
      '(?<![\\w\$.])([\\w\$]+)\\s*=(?![=>])\\s*${path}dataInstancesDao'
          '(?![\\w\$.(])',
      '\\bget\\s+([\\w\$]+)\\s*=>\\s*${path}dataInstancesDao(?![\\w\$.(])',
    ]) {
      for (final name in declared(pattern)) {
        tables.add('${RegExp.escape(name)}\\s*\\.\\s*table');
      }
    }
    final manager = '$path(?:${_alternation({
          r'managers\s*\.\s*dataInstances',
          ...managers
        })})'
        '(?![\\w\$.(])';
    for (final name
        in declared('(?<![\\w\$.])([\\w\$]+)\\s*=(?![=>])\\s*$manager')) {
      managers.add(RegExp.escape(name));
    }
  }
  return (tables: tables, managers: managers);
}

String _alternation(Set<String> patterns) =>
    patterns.map((pattern) => '(?:$pattern)').join('|');

int _lineOf(String source, int offset) =>
    '\n'.allMatches(source.substring(0, offset)).length + 1;

/// The offset of the bracket closing the one at [open] in [code], whose
/// strings and comments are blanked; the end of [code] when none closes it.
int _closing(String code, int open) {
  var depth = 0;
  for (var i = open; i < code.length; i++) {
    final c = code[i];
    if (c == '(' || c == '[' || c == '{') depth++;
    if (c == ')' || c == ']' || c == '}') {
      depth--;
      if (depth == 0) return i;
    }
  }
  return code.length;
}

/// A declaration of a source: top-level, or a member of a class, mixin,
/// extension or enum.
class _Member {
  const _Member(this.name, this.start, this.end);

  final String? name;
  final int start;
  final int end;
}

/// String literals that run together: adjacent, or joined by `+`.
class _Chain {
  const _Chain(this.start, this.text);

  final int start;

  /// Their text as written, each interpolation and `+` operand between
  /// them marked `\x01code\x02`.
  final String text;
}

/// A string literal: where it starts and ends, and its parts, text as
/// written or interpolated code ([_Code]).
class _Literal {
  const _Literal(this.start, this.end, this.parts);

  final int start;
  final int end;
  final List<Object> parts;
}

class _Code {
  const _Code(this.code);

  final String code;
}

/// A Dart source lexed: [code] is the source with its comments and its
/// string literals' text blanked (newlines kept, so offsets and lines stay),
/// their quotes and interpolated code kept; [literals] are the strings.
class _Lexed {
  _Lexed(this._text) : _out = List<int>.of(_text.codeUnits) {
    _code(0, interpolation: false);
    literals.sort((a, b) => a.start.compareTo(b.start));
    code = String.fromCharCodes(_out);
  }

  final String _text;
  final List<int> _out;
  final literals = <_Literal>[];
  late final String code;

  static const _space = 0x20;
  static const _newline = 0x0A;

  void _blank(int from, int to) {
    for (var i = from; i < to && i < _out.length; i++) {
      if (_out[i] != _newline) _out[i] = _space;
    }
  }

  static bool _identifier(int c) =>
      (c >= 0x30 && c <= 0x39) ||
      (c >= 0x41 && c <= 0x5A) ||
      (c >= 0x61 && c <= 0x7A) ||
      c == 0x5F ||
      c == 0x24;

  /// Lexes code from [i] to the end, or, in an [interpolation], to past
  /// the `}` that closes it.
  int _code(int i, {required bool interpolation}) {
    final t = _text;
    var depth = 0;
    while (i < t.length) {
      if (t.startsWith('//', i)) {
        final end = t.indexOf('\n', i);
        final to = end < 0 ? t.length : end;
        _blank(i, to);
        i = to;
      } else if (t.startsWith('/*', i)) {
        var nested = 1;
        var j = i + 2;
        while (j < t.length && nested > 0) {
          if (t.startsWith('/*', j)) {
            nested++;
            j += 2;
          } else if (t.startsWith('*/', j)) {
            nested--;
            j += 2;
          } else {
            j++;
          }
        }
        _blank(i, j);
        i = j;
      } else if (t[i] == "'" || t[i] == '"') {
        final raw = i > 0 &&
            t[i - 1] == 'r' &&
            (i < 2 || !_identifier(t.codeUnitAt(i - 2)));
        i = _string(i, raw: raw);
      } else if (t[i] == '{') {
        depth++;
        i++;
      } else if (t[i] == '}') {
        if (interpolation && depth == 0) return i + 1;
        depth--;
        i++;
      } else {
        i++;
      }
    }
    return i;
  }

  int _string(int start, {required bool raw}) {
    final t = _text;
    final quote = t[start];
    final close = t.startsWith(quote * 3, start) ? quote * 3 : quote;
    final parts = <Object>[];
    final text = StringBuffer();
    var i = start + close.length;
    while (i < t.length && !t.startsWith(close, i)) {
      if (close.length == 1 && t[i] == '\n') break;
      if (!raw && t[i] == r'\' && i + 1 < t.length) {
        text.write(t.substring(i, i + 2));
        _blank(i, i + 2);
        i += 2;
      } else if (!raw && t.startsWith(r'${', i)) {
        parts.add(text.toString());
        text.clear();
        _blank(i, i + 2);
        final end = _code(i + 2, interpolation: true);
        parts.add(_Code(t.substring(i + 2, end - 1)));
        _blank(end - 1, end);
        i = end;
      } else if (!raw &&
          t[i] == r'$' &&
          i + 1 < t.length &&
          _identifier(t.codeUnitAt(i + 1)) &&
          t[i + 1] != r'$') {
        var j = i + 1;
        while (j < t.length && _identifier(t.codeUnitAt(j)) && t[j] != r'$') {
          j++;
        }
        parts.add(text.toString());
        text.clear();
        parts.add(_Code(t.substring(i + 1, j)));
        _blank(i, i + 1);
        i = j;
      } else {
        text.write(t[i]);
        _blank(i, i + 1);
        i++;
      }
    }
    parts.add(text.toString());
    final end = t.startsWith(close, i) ? i + close.length : i;
    literals.add(_Literal(start, end, parts));
    return end;
  }

  /// The literals that run together, each run once.
  List<_Chain> chains() {
    final chains = <_Chain>[];
    final adjacent = RegExp(r'^\s*\+?\s*$');
    final operand = RegExp(r'^\s*\+\s*([\w$.]+(?:\(\s*\))?)\s*\+\s*$');
    final last = RegExp(r'^\s*\+\s*([\w$.]+(?:\(\s*\))?)');
    String partsText(_Literal literal) => literal.parts
        .map((part) => part is _Code ? '\x01${part.code}\x02' : part)
        .join();
    var i = 0;
    while (i < literals.length) {
      final first = literals[i];
      final text = StringBuffer(partsText(first));
      var end = first.end;
      i++;
      while (i < literals.length && literals[i].start >= end) {
        final gap = code.substring(end, literals[i].start);
        final between = operand.firstMatch(gap);
        if (adjacent.hasMatch(gap)) {
          text.write(partsText(literals[i]));
        } else if (between != null) {
          text
            ..write('\x01${between[1]}\x02')
            ..write(partsText(literals[i]));
        } else {
          break;
        }
        end = literals[i].end;
        i++;
      }
      final after = last.firstMatch(code.substring(end));
      if (after != null) text.write('\x01${after[1]}\x02');
      chains.add(_Chain(first.start, text.toString()));
      // A literal inside an interpolation of this run is a run of its own.
      while (i < literals.length && literals[i].start < end) {
        chains.add(_Chain(literals[i].start, partsText(literals[i])));
        i++;
      }
    }
    return chains;
  }

  /// The declarations of the source, top-level and in each class, mixin,
  /// extension or enum body, with their names.
  List<_Member> members() {
    final stack = <String>[];
    final members = <_Member>[];
    var start = 0;
    bool atContainer() => stack.isEmpty || stack.last == 'class';
    void end(int at) {
      members.add(_Member(_nameOf(code.substring(start, at)), start, at));
      start = at;
    }

    for (var i = 0; i < code.length; i++) {
      switch (code[i]) {
        case '(' || '[':
          stack.add(code[i]);
        case ')' || ']':
          if (stack.isNotEmpty) stack.removeLast();
        case '{':
          if (atContainer() &&
              RegExp(r'\b(?:class|mixin|extension|enum)\b')
                  .hasMatch(code.substring(start, i))) {
            stack.add('class');
            start = i + 1;
          } else {
            stack.add('{');
          }
        case '}':
          if (stack.isEmpty) break;
          final top = stack.removeLast();
          if (top == 'class') {
            start = i + 1;
          } else if (top == '{' && atContainer()) {
            end(i + 1);
          }
        case ';':
          if (atContainer()) end(i + 1);
      }
    }
    return members;
  }

  /// A declaration's name: a getter's or setter's, a function's or
  /// method's, or a variable's, whichever its text names first.
  static String? _nameOf(String declaration) {
    final text =
        declaration.replaceAll(RegExp(r'@[\w$.]+(?:\s*\([^()]*\))?'), ' ');
    final matches = [
      RegExp(r'\b(?:get|set)\s+([\w$]+)').firstMatch(text),
      RegExp(r'([\w$]+)\s*(?:<[^(){};=]*>)?\s*\(').firstMatch(text),
      RegExp(r'([\w$]+)\s*=(?![=>])').firstMatch(text),
    ].whereType<RegExpMatch>().toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    return matches.isEmpty ? null : matches.first[1];
  }
}
