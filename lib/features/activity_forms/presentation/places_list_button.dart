import 'package:datarunmobile/features/assignment/presentation/assignment_screen.dart';
import 'package:datarunmobile/generated/l10n.dart';
import 'package:flutter/material.dart';

/// «الأماكن»: the activity's old place list (the assignment list), one tap
/// from the home's bar.
///
/// TEMPORARY. The owner's decision of 2026-12-21 (option (b), the
/// form-first home) keeps the place list reachable in 6.1.3 only, while
/// the forms home is new to the field; the next app release removes this
/// button with the list itself (option (c), its retirement). The main
/// path (home, a form's summary or "+", the form) never goes through it
/// (`test/features/activity_forms/form_first_home_test.dart`). Build
/// nothing new on it.
///
/// [compact], it is an icon named by its tooltip (and so by its semantic
/// label), and the activity's name, the bar's title, takes the room.
class PlacesListButton extends StatelessWidget {
  const PlacesListButton(
      {super.key, required this.activityId, this.compact = false});

  final String activityId;
  final bool compact;

  /// Whether the button goes [compact] on a bar titled [name]: at a text
  /// size above 1.3, or when [name] would not fit whole beside its label
  /// (and the ▾ when [switcher]), as the bar lays them out.
  static bool compactFor(BuildContext context, String name,
      {required bool switcher}) {
    final media = MediaQuery.of(context);
    if (media.textScaler.scale(1) > 1.3) return true;
    final theme = Theme.of(context);
    double width(String text, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: media.textScaler,
        locale: Localizations.maybeLocaleOf(context),
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    // The label's button: its padding, icon and gap around its text.
    final button = 12 +
        18 +
        8 +
        width(S.of(context).placesList, theme.textTheme.labelLarge) +
        12;
    final room = media.size.width -
        kToolbarHeight -
        2 * NavigationToolbar.kMiddleSpacing -
        button -
        (switcher ? 4 + 24 : 0);
    final title =
        theme.appBarTheme.titleTextStyle ?? theme.textTheme.titleLarge;
    return width(name, title) > room;
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    if (compact) {
      return IconButton(
        key: const ValueKey('places-list'),
        tooltip: s.placesList,
        onPressed: () => openPlacesList(context, activityId),
        icon: const Icon(Icons.place_outlined),
      );
    }
    final bar = AppBarTheme.of(context);
    return TextButton.icon(
      key: const ValueKey('places-list'),
      // In the bar's own colour: the app's text buttons take the primary,
      // which is the light bar's background.
      style: TextButton.styleFrom(
        foregroundColor:
            bar.foregroundColor ?? Theme.of(context).colorScheme.onPrimary,
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      onPressed: () => openPlacesList(context, activityId),
      icon: const Icon(Icons.place_outlined),
      label: Text(s.placesList),
    );
  }
}

/// Opens the place list of [activityId] (temporary, see [PlacesListButton]).
Future<void> openPlacesList(BuildContext context, String activityId) =>
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AssignmentScreen(activityId: activityId),
    ));
