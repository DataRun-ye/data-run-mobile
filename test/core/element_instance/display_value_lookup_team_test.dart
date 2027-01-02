import 'package:datarunmobile/core/element_instance/display_value_lookup.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/value_type.dart';
import 'package:datarunmobile/features/form/application/map_value_to_display.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:datarunmobile/di/injection.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

/// A Team field holds one of the supervisor's managed teams, which are kept
/// apart from his own teams; the saved value must still show the team.
void main() {
  late AppDatabase db;

  setUpAll(() => S.load(const Locale('en')));

  setUp(() async {
    await appLocator.reset();
    db = AppDatabase(executor: NativeDatabase.memory(), userId: 'test-user');
    appLocator.registerSingleton<AppDatabase>(db);
    await db.into(db.teams).insert(TeamsCompanion.insert(
        id: 'supervisor', activity: 'itn', code: const Value('S1')));
    await db.into(db.managedTeams).insert(ManagedTeamsCompanion.insert(
        id: 'team-573',
        activity: 'itn',
        managedBy: 'supervisor',
        code: const Value('573')));
  });

  tearDown(() async {
    await db.close();
    await appLocator.reset();
  });

  test('shows managed and own teams by code', () async {
    final lookup = DisplayValueLookup();

    expect(await lookup.getTeamById('team-573'), 'Team 573');
    expect(await lookup.getTeamById('supervisor'), 'Team S1');
    expect(await lookup.getTeamById('unknown'), isNull);
  });

  test('an empty Team value shows nothing, not the word null', () async {
    final mapper = MapValueToDisplay(lookup: DisplayValueLookup());

    expect(await mapper.map(ValueType.Team, null), isNull);
    expect(await mapper.map(ValueType.Team, 'team-573'), 'Team 573');
  });
}
