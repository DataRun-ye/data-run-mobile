// Rolls out a DataRun release on Google Play with an in-app update priority,
// through the Google Play Developer API. See ../README.md.
//
// The service account key is read from the file the caller names and kept in
// memory only; this tool never writes, copies or prints it.
import 'dart:io';

import 'package:googleapis/androidpublisher/v3.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:play_rollout/release_plan.dart';

const _usage = '''
Usage: dart run bin/play_rollout.dart --version-code <code> [options]

  --service-account <file>  The Play service account's JSON key. Or set
                            PLAY_SERVICE_ACCOUNT_JSON to the file's path.
  --version-code <code>     The version code to roll out (the number after
                            "+" in pubspec.yaml: 6.1.3+58 is 58).
  --aab <file>              Upload this app bundle in the same edit. Leave it
                            out when the bundle is already in a draft release.
  --release-name <name>     The release's name, when no draft gives one.
  --track <track>           Default: production.
  --priority <0-5>          In-app update priority. Default: 4, which the app
                            requires before it can be used.
  --rollout <fraction>      Share of users, above 0 and at most 1. Default: 1.
  --package <name>          Default: org.datarun.app.
  --commit                  Publish. Without it, the edit is only validated
                            and then discarded: nothing changes on Play.
''';

Future<void> main(List<String> arguments) async {
  final Map<String, String?> options;
  try {
    options = _parse(arguments);
  } on FormatException catch (error) {
    stderr
      ..writeln(error.message)
      ..writeln(_usage);
    exitCode = 64;
    return;
  }
  if (options.containsKey('help')) {
    stdout.writeln(_usage);
    return;
  }

  final keyPath = options['service-account'] ??
      Platform.environment['PLAY_SERVICE_ACCOUNT_JSON'];
  final versionCode = options['version-code'];
  if (keyPath == null || versionCode == null) {
    stderr
      ..writeln('The service account key and the version code are required.')
      ..writeln(_usage);
    exitCode = 64;
    return;
  }
  final packageName = options['package'] ?? 'org.datarun.app';
  final trackName = options['track'] ?? 'production';
  final priority =
      int.tryParse(options['priority'] ?? '$requiredUpdatePriority');
  final fraction =
      options['rollout'] == null ? null : double.tryParse(options['rollout']!);
  final commit = options.containsKey('commit');
  if (priority == null || (options['rollout'] != null && fraction == null)) {
    stderr.writeln('--priority takes a whole number, --rollout a fraction.');
    exitCode = 64;
    return;
  }

  final ServiceAccountCredentials credentials;
  try {
    credentials =
        ServiceAccountCredentials.fromJson(File(keyPath).readAsStringSync());
  } on Object {
    stderr.writeln('Cannot read a service account key from $keyPath.');
    exitCode = 66;
    return;
  }

  final client = await clientViaServiceAccount(
      credentials, [AndroidPublisherApi.androidpublisherScope]);
  final api = AndroidPublisherApi(client);
  String? editId;
  try {
    final insertedId = (await api.edits.insert(AppEdit(), packageName)).id;
    if (insertedId == null) throw RolloutRefused('Google Play gave no edit.');
    editId = insertedId;

    final aabPath = options['aab'];
    if (aabPath != null) {
      final aab = File(aabPath);
      stdout.writeln('Uploading ${aab.path} ...');
      final bundle = await api.edits.bundles.upload(
        packageName,
        editId,
        uploadMedia: Media(aab.openRead(), aab.lengthSync(),
            contentType: 'application/octet-stream'),
      );
      if ('${bundle.versionCode}' != versionCode) {
        throw RolloutRefused('The bundle is version code '
            '${bundle.versionCode}, not $versionCode.');
      }
    }

    final current = await api.edits.tracks.get(packageName, editId, trackName);
    stdout
      ..writeln('$packageName, $trackName track now:')
      ..writeln(describeTrack(current));

    final planned = planRollout(
      current,
      versionCode: versionCode,
      priority: priority,
      userFraction: fraction,
      releaseName: options['release-name'],
    );
    await api.edits.tracks.update(planned, packageName, editId, trackName);
    await api.edits.validate(packageName, editId);
    stdout
      ..writeln('After this edit (validated by Google Play):')
      ..writeln(describeTrack(planned));

    if (commit) {
      await api.edits.commit(packageName, editId);
      editId = null;
      stdout.writeln('Committed: Google Play publishes it after any review.');
    } else {
      stdout.writeln('Not committed (no --commit): the edit is discarded.');
    }
  } on RolloutRefused catch (refusal) {
    stderr.writeln(refusal.message);
    exitCode = 1;
  } on DetailedApiRequestError catch (error) {
    stderr.writeln('Google Play refused: ${error.status} ${error.message}');
    exitCode = 1;
  } finally {
    if (editId != null) {
      try {
        await api.edits.delete(packageName, editId);
      } on Object {
        // An abandoned edit expires on its own.
      }
    }
    client.close();
  }
}

Map<String, String?> _parse(List<String> arguments) {
  const flags = {'commit', 'help'};
  const valued = {
    'service-account',
    'version-code',
    'aab',
    'release-name',
    'track',
    'priority',
    'rollout',
    'package',
  };
  final options = <String, String?>{};
  for (var i = 0; i < arguments.length; i++) {
    final argument = arguments[i];
    if (!argument.startsWith('--')) {
      throw FormatException('Unexpected argument: $argument');
    }
    final name = argument.substring(2);
    if (flags.contains(name)) {
      options[name] = null;
    } else if (valued.contains(name) && i + 1 < arguments.length) {
      options[name] = arguments[++i];
    } else {
      throw FormatException('Unknown or incomplete option: $argument');
    }
  }
  return options;
}
