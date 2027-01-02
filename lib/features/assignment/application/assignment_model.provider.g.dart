// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'assignment_model.provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The activity's assignments, each with how many forms it is granted and
/// how many of those are on the phone. An assignment's own forms are read
/// where they are shown (its detail page, the form chooser).

@ProviderFor(assignments)
final assignmentsProvider = AssignmentsFamily._();

/// The activity's assignments, each with how many forms it is granted and
/// how many of those are on the phone. An assignment's own forms are read
/// where they are shown (its detail page, the form chooser).

final class AssignmentsProvider extends $FunctionalProvider<
        AsyncValue<List<AssignmentModel>>,
        List<AssignmentModel>,
        FutureOr<List<AssignmentModel>>>
    with
        $FutureModifier<List<AssignmentModel>>,
        $FutureProvider<List<AssignmentModel>> {
  /// The activity's assignments, each with how many forms it is granted and
  /// how many of those are on the phone. An assignment's own forms are read
  /// where they are shown (its detail page, the form chooser).
  AssignmentsProvider._(
      {required AssignmentsFamily super.from, required String super.argument})
      : super(
          retry: null,
          name: r'assignmentsProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$assignmentsHash();

  @override
  String toString() {
    return r'assignmentsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<AssignmentModel>> $createElement(
          $ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<AssignmentModel>> create(Ref ref) {
    final argument = this.argument as String;
    return assignments(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AssignmentsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$assignmentsHash() => r'4a6e71b7a7d9836e3fc421e7c12d2f68a5015061';

/// The activity's assignments, each with how many forms it is granted and
/// how many of those are on the phone. An assignment's own forms are read
/// where they are shown (its detail page, the form chooser).

final class AssignmentsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<AssignmentModel>>, String> {
  AssignmentsFamily._()
      : super(
          retry: null,
          name: r'assignmentsProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// The activity's assignments, each with how many forms it is granted and
  /// how many of those are on the phone. An assignment's own forms are read
  /// where they are shown (its detail page, the form chooser).

  AssignmentsProvider call(
    String activityId,
  ) =>
      AssignmentsProvider._(argument: activityId, from: this);

  @override
  String toString() => r'assignmentsProvider';
}
