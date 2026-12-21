import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/activity_model.dart';

/// The activities stored on the phone, each by its name and state, in the
/// stored order. Nothing else is read: the home names its activity only.
Future<List<ActivityModel>> readActivities(AppDatabase db) async => [
      for (final activity in await db.select(db.activities).get())
        ActivityModel(
          id: activity.id,
          code: activity.code,
          name: activity.name,
          disabled: activity.disabled ?? false,
        ),
    ];
