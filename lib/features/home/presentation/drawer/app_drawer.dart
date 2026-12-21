import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/app/theme/color_scheme_extension.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/data/record_placement.dart' show teamLabelOf;
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/features/home/presentation/drawer/app_drawer_sync_item.dart';
import 'package:datarunmobile/features/home/presentation/drawer/app_drawer_version_item.dart';
import 'package:datarunmobile/features/home/presentation/practice_bar.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:stacked_services/stacked_services.dart';

class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  final _user = appLocator<AuthManager>().activeUserSession;

  /// The person's own teams, by code, as the app names them («الفريق 7»):
  /// read once, when the drawer opens.
  late final Future<String?> _ownTeams = _readOwnTeams(_user?.userTeamsUIDs);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final user = _user;
    final name = user?.firstName ?? '-';
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: <Widget>[
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(
              color: cs.isDark ? cs.onSecondary : cs.primary,
            ),
            accountName: Text(name),
            // The account and the person's own team, by code only: on the
            // shorter line, which holds both at a large text size.
            accountEmail: FutureBuilder<String?>(
              future: _ownTeams,
              builder: (context, teams) => Text(
                [
                  user?.username ?? '-',
                  if (teams.data case final team?) team,
                ].join(' · '),
                key: const ValueKey('drawer-account-line'),
              ),
            ),
            currentAccountPicture: CircleAvatar(
              child: Text(user?.firstName?.substring(0, 1) ?? '-'),
            ),
          ),
          ListTile(
            style: ListTileStyle.drawer,
            leading: const Icon(Icons.settings),
            title: Text(S.of(context).settings),
            onTap: () async {
              appLocator<NavigationService>().back();

              appLocator<NavigationService>().navigateToSettingsView();
            },
          ),
          const Divider(),
          const DrawerSyncItem(),
          const Divider(),
          if (user?.practice == true) ...[
            ListTile(
              style: ListTileStyle.drawer,
              leading: const Icon(Icons.logout),
              title: Text(S.of(context).leavePractice),
              subtitle: Text(S.of(context).leavePracticeHint),
              // The same confirmation as the practice bar's button: the
              // practice data is deleted, and that cannot be undone.
              onTap: () =>
                  confirmLeavePractice(context, appLocator<AuthManager>()),
            ),
            const Divider(),
          ],
          const DrawerAppVersionItem(),
        ],
      ),
    );
  }
}

/// The teams [teamIds] by their codes, in order, as one line; null for
/// none on the phone.
Future<String?> _readOwnTeams(List<String>? teamIds) async {
  if (teamIds == null || teamIds.isEmpty) return null;
  final db = appLocator<AppDatabase>();
  final teams =
      await (db.select(db.teams)..where((t) => t.id.isIn(teamIds))).get();
  if (teams.isEmpty) return null;
  return ([for (final team in teams) teamLabelOf(team.code)]..sort())
      .join(S.current.listSeparator);
}
