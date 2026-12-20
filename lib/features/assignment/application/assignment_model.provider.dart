import 'package:datarunmobile/app/di/injection.dart';
import 'package:datarunmobile/database/app_database.dart';
import 'package:datarunmobile/database/shared/assignment_model.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'assignment_model.provider.g.dart';

/// The activity's assignments, each with how many forms it is granted and
/// how many of those are on the phone. An assignment's own forms are read
/// where they are shown (its detail page, the form chooser).
@riverpod
Future<List<AssignmentModel>> assignments(
  Ref ref,
  String activityId,
) =>
    appLocator<AppDatabase>()
        .assignmentsDao
        .allAssignments(activityId: activityId);
