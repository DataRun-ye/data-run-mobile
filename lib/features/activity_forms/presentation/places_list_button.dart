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
class PlacesListButton extends StatelessWidget {
  const PlacesListButton({super.key, required this.activityId});

  final String activityId;

  @override
  Widget build(BuildContext context) {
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
      label: Text(S.of(context).placesList),
    );
  }
}

/// Opens the place list of [activityId] (temporary, see [PlacesListButton]).
Future<void> openPlacesList(BuildContext context, String activityId) =>
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => AssignmentScreen(activityId: activityId),
    ));
