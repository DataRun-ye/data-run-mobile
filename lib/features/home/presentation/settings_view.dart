import 'package:datarunmobile/commons/custom_widgets/async_value.widget.dart';
import 'package:datarunmobile/data/app_about_info.provider.dart';
import 'package:datarunmobile/features/home/presentation/drawer/about_page.dart';
import 'package:datarunmobile/features/settings/presentation/appearance_tab.dart';
import 'package:datarunmobile/features/settings/presentation/sync_tab_view.dart';
import 'package:datarunmobile/features/settings/presentation/user_settings_tab_view.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The settings, one tab each: the account, the sync (when the last one
/// completed), the look, and the app.
class SettingsView extends StatelessWidget {
  const SettingsView();

  /// A tab's room around its label: Material's 16 dp on each side.
  static const _labelPadding = 16.0;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final labels = [s.userSettings, s.syncSettings, s.appearance, s.about];
    // The tabs share the width while each label fits its share whole;
    // when one does not (a large text size), each tab takes its label's
    // width and the bar scrolls.
    final style = TabBarTheme.of(context).labelStyle ??
        Theme.of(context).textTheme.titleSmall ??
        const TextStyle();
    final share = MediaQuery.sizeOf(context).width / labels.length;
    final fits = labels.every((label) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        locale: Localizations.maybeLocaleOf(context),
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width + 2 * _labelPadding <= share;
    });
    return DefaultTabController(
      length: labels.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.settings),
          bottom: TabBar(
            isScrollable: !fits,
            tabAlignment: fits ? TabAlignment.fill : TabAlignment.start,
            tabs: [
              for (final (label, icon) in [
                (labels[0], Icons.person),
                (labels[1], Icons.sync),
                (labels[2], Icons.color_lens),
                (labels[3], Icons.info),
              ])
                Tab(icon: Icon(icon), text: label),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: [
              const UserSettingsTabView(),
              const SyncSettingTabView(),
              const AppearanceTab(),
              Consumer(
                builder: (BuildContext context, WidgetRef ref, Widget? child) {
                  final appAboutAsync = ref.watch(appAboutInfoProvider);
                  return AsyncValueWidget(
                    value: appAboutAsync,
                    valueBuilder: (AppAbout appAbout) =>
                        AboutPage(appAbout: appAbout),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
