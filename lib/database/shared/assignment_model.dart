import 'package:datarunmobile/database/shared/assignment_status.dart';
import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:equatable/equatable.dart';

class AssignmentModel with EquatableMixin {
  AssignmentModel({
    required this.id,
    this.activity,
    required this.orgUnit,
    required this.team,
    this.status = AssignmentStatus.NOT_STARTED,
    this.startDay,
    this.startDate,
    this.dueDate,
    this.rescheduledDate,
    this.formCount = 0,
    this.availableFormCount = 0,
    this.addableFormCount = 0,
  });

  /// assignment
  final String id;

  final IdentifiableModel? activity;
  final IdentifiableModel team;
  final IdentifiableModel orgUnit;
  final AssignmentStatus status;
  final int? startDay;
  final DateTime? startDate;
  final DateTime? dueDate;
  final DateTime? rescheduledDate;
  /// The forms the assignment is granted.
  final int formCount;

  /// The granted forms stored on the phone.
  final int availableFormCount;

  /// The stored forms whose grant lets the person add a record: those the
  /// form button offers (`grantAllowsAdding`).
  final int addableFormCount;

  @override
  List<Object?> get props => [
        id,
        activity,
        orgUnit,
        team,
        // scope,
        status,
        startDay,
        startDate,
        dueDate,
        rescheduledDate,
        formCount,
        availableFormCount,
        addableFormCount,
        // allocatedResources,
        // reportedResources
      ];

  AssignmentModel copyWith({
    String? id,
    IdentifiableModel? activity,
    IdentifiableModel? team,
    IdentifiableModel? orgUnit,
    AssignmentStatus? status,
    int? startDay,
    DateTime? startDate,
    DateTime? dueDate,
    DateTime? rescheduledDate,
    int? formCount,
    int? availableFormCount,
    int? addableFormCount,
  }) {
    return AssignmentModel(
      id: id ?? this.id,
      activity: activity ?? this.activity,
      team: team ?? this.team,
      orgUnit: orgUnit ?? this.orgUnit,
      status: status ?? this.status,
      startDay: startDay ?? this.startDay,
      startDate: startDate ?? this.startDate,
      dueDate: dueDate ?? this.dueDate,
      rescheduledDate: rescheduledDate ?? this.rescheduledDate,
      formCount: formCount ?? this.formCount,
      availableFormCount: availableFormCount ?? this.availableFormCount,
      addableFormCount: addableFormCount ?? this.addableFormCount,
    );
  }
}
