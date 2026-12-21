import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/activity_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final activityListProvider = FutureProvider.autoDispose<List<ActivityModel>>(
  (ref) => loadActivityList(appLocator<AppDatabase>()),
);

/// The activities stored on the phone, each by its name, in the stored
/// order. Nothing else is read: a card names its activity only.
Future<List<ActivityModel>> loadActivityList(AppDatabase db) async => [
      for (final activity in await db.select(db.activities).get())
        ActivityModel(
          id: activity.id,
          code: activity.code,
          name: activity.name,
          disabled: activity.disabled ?? false,
        ),
    ];
