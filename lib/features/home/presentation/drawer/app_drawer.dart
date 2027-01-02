import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/app/stacked/app.router.dart';
import 'package:datarunmobile/app/theme/color_scheme_extension.dart';
import 'package:datarunmobile/core/auth/auth_manager.dart';
import 'package:datarunmobile/core/util/team_label.dart';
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
    final textTheme = Theme.of(context).textTheme;
    // The bar's colours in the light theme; in the dark one, whose primary
    // is a bright yellow, the secondary pair's dark side.
    final background = cs.isDark ? cs.onSecondary : cs.primary;
    final foreground = cs.isDark ? cs.secondary : cs.onPrimary;
    final user = _user;
    // An empty or blank first name reads «-», as none does; its first
    // letter (a whole character) is the avatar's.
    final firstName = user?.firstName?.trim() ?? '';
    final name = firstName.isEmpty ? '-' : firstName;
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: <Widget>[
          // The person: the avatar, then the name and the account line
          // under it. The header grows with the text, so at a large text
          // size nothing draws over the avatar (Material's account header
          // keeps a fixed height, its lines over the avatar at text 2.0).
          Container(
            key: const ValueKey('drawer-header'),
            color: background,
            padding: EdgeInsetsDirectional.fromSTEB(
                16, MediaQuery.paddingOf(context).top + 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 32,
                  child: Text(name.characters.first),
                ),
                const SizedBox(height: 12),
                Text(name,
                    style: textTheme.titleMedium?.copyWith(color: foreground)),
                // The account and the person's own team, by code only.
                FutureBuilder<String?>(
                  future: _ownTeams,
                  builder: (context, teams) => Text(
                    [
                      user?.username ?? '-',
                      if (teams.data case final team?) team,
                    ].join(' · '),
                    key: const ValueKey('drawer-account-line'),
                    style: textTheme.bodyMedium?.copyWith(color: foreground),
                  ),
                ),
              ],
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

/// The teams [teamIds] by their codes, in the codes' order
/// ([teamLabelsInOrder]), as one line; null for none on the phone.
Future<String?> _readOwnTeams(List<String>? teamIds) async {
  if (teamIds == null || teamIds.isEmpty) return null;
  final db = appLocator<AppDatabase>();
  final teams =
      await (db.select(db.teams)..where((t) => t.id.isIn(teamIds))).get();
  if (teams.isEmpty) return null;
  return teamLabelsInOrder([for (final team in teams) team.code])
      .join(S.current.listSeparator);
}
