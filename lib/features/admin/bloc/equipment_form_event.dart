part of 'equipment_form_bloc.dart';

sealed class EquipmentFormEvent extends Equatable {
  const EquipmentFormEvent();

  @override
  List<Object?> get props => [];
}

final class EquipmentNameChanged extends EquipmentFormEvent {
  const EquipmentNameChanged(this.name);

  final String name;

  @override
  List<Object?> get props => [name];
}

// для існуючої категорії можна одразу підставити її ілюстрацію
final class EquipmentCategoryChanged extends EquipmentFormEvent {
  const EquipmentCategoryChanged(this.category, {this.illustration});

  final String category;
  final String? illustration;

  @override
  List<Object?> get props => [category, illustration];
}

final class EquipmentCodeChanged extends EquipmentFormEvent {
  const EquipmentCodeChanged(this.code);

  final String code;

  @override
  List<Object?> get props => [code];
}

final class EquipmentSummaryChanged extends EquipmentFormEvent {
  const EquipmentSummaryChanged(this.summary);

  final String summary;

  @override
  List<Object?> get props => [summary];
}

// комплектація вводиться через кому
final class EquipmentKitChanged extends EquipmentFormEvent {
  const EquipmentKitChanged(this.kit);

  final String kit;

  @override
  List<Object?> get props => [kit];
}

final class EquipmentRoomChanged extends EquipmentFormEvent {
  const EquipmentRoomChanged(this.room);

  final String room;

  @override
  List<Object?> get props => [room];
}

final class EquipmentIllustrationChanged extends EquipmentFormEvent {
  const EquipmentIllustrationChanged(this.kind);

  final String kind;

  @override
  List<Object?> get props => [kind];
}

// кнопки «−» і «+» біля максимального терміну
final class EquipmentMaxDaysStepped extends EquipmentFormEvent {
  const EquipmentMaxDaysStepped(this.delta);

  final int delta;

  @override
  List<Object?> get props => [delta];
}

final class EquipmentApprovalToggled extends EquipmentFormEvent {
  const EquipmentApprovalToggled(this.requiresApproval);

  final bool requiresApproval;

  @override
  List<Object?> get props => [requiresApproval];
}

final class EquipmentStateChanged extends EquipmentFormEvent {
  const EquipmentStateChanged(this.state);

  final EquipmentState state;

  @override
  List<Object?> get props => [state];
}

final class EquipmentServiceUntilChanged extends EquipmentFormEvent {
  const EquipmentServiceUntilChanged(this.date);

  final DateTime date;

  @override
  List<Object?> get props => [date];
}

// фото з камери чи галереї: поки що лише шлях на пристрої, у сховище піде під час збереження
final class EquipmentPhotoAdded extends EquipmentFormEvent {
  const EquipmentPhotoAdded(this.localPath);

  final String localPath;

  @override
  List<Object?> get props => [localPath];
}

final class EquipmentPhotoRemoved extends EquipmentFormEvent {
  const EquipmentPhotoRemoved(this.index);

  final int index;

  @override
  List<Object?> get props => [index];
}

final class EquipmentSaveRequested extends EquipmentFormEvent {
  const EquipmentSaveRequested();
}

final class EquipmentDeleteRequested extends EquipmentFormEvent {
  const EquipmentDeleteRequested();
}
