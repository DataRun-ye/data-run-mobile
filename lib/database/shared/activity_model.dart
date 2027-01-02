import 'package:datarunmobile/database/shared/d_identifiable_model.dart';
import 'package:equatable/equatable.dart';

/// An activity as the home lists it: its name, and whether the server
/// still gives it to the user.
class ActivityModel extends IdentifiableModel with EquatableMixin {
  ActivityModel({
    required super.id,
    super.code,
    required super.name,
    super.label,
    this.disabled = false,
  });

  final bool disabled;

  @override
  List<Object?> get props => [id, name, disabled];
}
