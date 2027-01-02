import 'package:googleapis/androidpublisher/v3.dart';
import 'package:play_rollout/release_plan.dart';
import 'package:test/test.dart';

void main() {
  final notes = [LocalizedText(language: 'ar', text: 'إصلاحات')];

  Track production(List<TrackRelease> releases) =>
      Track(track: 'production', releases: releases);

  test('rolls the draft out to everyone with priority 4, keeping its notes',
      () {
    final planned = planRollout(
      production([
        TrackRelease(name: '6.1.2', versionCodes: ['57'], status: 'completed'),
        TrackRelease(
          name: '6.1.3',
          versionCodes: ['58'],
          status: 'draft',
          releaseNotes: notes,
        ),
      ]),
      versionCode: '58',
    );

    final release = planned.releases!.single;
    expect(release.versionCodes, ['58']);
    expect(release.status, 'completed');
    expect(release.inAppUpdatePriority, 4);
    expect(release.userFraction, isNull);
    expect(release.name, '6.1.3');
    expect(release.releaseNotes, notes);
  });

  test(
      'a version without a draft (a bundle uploaded in the same edit) gets '
      'the given name', () {
    final planned = planRollout(
      production([
        TrackRelease(versionCodes: ['57'], status: 'completed'),
      ]),
      versionCode: '58',
      releaseName: '6.1.3',
    );
    expect(planned.releases!.single.name, '6.1.3');
    expect(planned.releases!.single.inAppUpdatePriority, 4);
  });

  test('a staged rollout keeps the release the others still get', () {
    final previous = TrackRelease(versionCodes: ['57'], status: 'completed');
    final planned = planRollout(
      production([previous]),
      versionCode: '58',
      userFraction: 0.2,
    );

    expect(planned.releases, hasLength(2));
    final release = planned.releases!.first;
    expect(release.status, 'inProgress');
    expect(release.userFraction, 0.2);
    expect(release.inAppUpdatePriority, 4);
    expect(planned.releases!.last, same(previous));
  });

  test('refuses a version already rolled out: its priority cannot change', () {
    for (final status in ['completed', 'inProgress', 'halted']) {
      expect(
        () => planRollout(
          production([
            TrackRelease(versionCodes: ['58'], status: status),
          ]),
          versionCode: '58',
        ),
        throwsA(isA<RolloutRefused>()),
        reason: status,
      );
    }
  });

  test('refuses a priority outside 0 to 5 and a fraction outside (0, 1]', () {
    expect(() => planRollout(production([]), versionCode: '58', priority: 6),
        throwsA(isA<RolloutRefused>()));
    expect(
        () => planRollout(production([]), versionCode: '58', userFraction: 0),
        throwsA(isA<RolloutRefused>()));
  });
}
