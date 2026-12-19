import 'package:googleapis/androidpublisher/v3.dart';

/// The app treats a release rolled out with this priority or higher as
/// required (`lib/core/update/app_update_check.dart`).
const int requiredUpdatePriority = 4;

/// The track as it should be once [versionCode] is rolled out with the
/// in-app update [priority].
///
/// Google Play takes the priority only when a release is rolled out and never
/// changes it afterwards, so a version already rolled out is refused. A draft
/// of the same version (created in the Play Console) gives its name and notes.
/// A full rollout ([userFraction] null or 1) leaves only the new release on
/// the track; a staged one keeps the completed release the other users get.
Track planRollout(
  Track current, {
  required String versionCode,
  int priority = requiredUpdatePriority,
  double? userFraction,
  String? releaseName,
}) {
  if (priority < 0 || priority > 5) {
    throw RolloutRefused('Priority must be 0 to 5, not $priority.');
  }
  if (userFraction != null && (userFraction <= 0 || userFraction > 1)) {
    throw RolloutRefused(
        'The rollout fraction must be above 0 and at most 1, not '
        '$userFraction.');
  }
  final releases = current.releases ?? const <TrackRelease>[];
  TrackRelease? draft;
  for (final release in releases) {
    if (!(release.versionCodes ?? const []).contains(versionCode)) continue;
    if (release.status != 'draft') {
      throw RolloutRefused(
          'Version code $versionCode is already ${release.status} on the '
          '${current.track} track; Google Play cannot change its in-app '
          'update priority. Upload a new version code.');
    }
    draft = release;
  }

  final staged = userFraction != null && userFraction < 1;
  final release = TrackRelease(
    name: releaseName ?? draft?.name,
    versionCodes: [versionCode],
    releaseNotes: draft?.releaseNotes,
    inAppUpdatePriority: priority,
    status: staged ? 'inProgress' : 'completed',
    userFraction: staged ? userFraction : null,
  );
  return Track(
    track: current.track,
    releases: [
      release,
      if (staged)
        ...releases.where((other) =>
            other.status == 'completed' &&
            !(other.versionCodes ?? const []).contains(versionCode)),
    ],
  );
}

class RolloutRefused implements Exception {
  RolloutRefused(this.message);

  final String message;

  @override
  String toString() => message;
}

/// One line per release, for showing the track before and after.
String describeTrack(Track track) {
  final releases = track.releases ?? const <TrackRelease>[];
  if (releases.isEmpty) return '  (no releases)';
  return releases.map((release) {
    final fraction =
        release.userFraction == null ? '' : ' to ${release.userFraction}';
    return '  ${release.name ?? '(no name)'}: version codes '
        '${(release.versionCodes ?? const []).join(', ')}, '
        '${release.status}$fraction, in-app update priority '
        '${release.inAppUpdatePriority ?? 0}';
  }).join('\n');
}
