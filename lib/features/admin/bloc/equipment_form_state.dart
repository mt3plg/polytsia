part of 'equipment_form_cubit.dart';

enum EquipmentFormStatus { editing, saving, saved, deleting, deleted }

class EquipmentFormState extends Equatable {
  const EquipmentFormState({
    required this.draft,
    required this.isNew,
    this.status = EquipmentFormStatus.editing,
    this.dirty = false,
    this.error,
  });

  // заготовка нової речі
  static const blank = Equipment(
    id: '',
    name: '',
    category: '',
    code: '',
    illustration: 'camera',
    background: AppColors.sky,
    room: '',
    photos: [AppColors.sky],
  );

  final Equipment draft;
  final bool isNew;
  final EquipmentFormStatus status;

  // є незбережені зміни — перед закриттям перепитаємо
  final bool dirty;
  final String? error;

  bool get busy => status == EquipmentFormStatus.saving || status == EquipmentFormStatus.deleting;

  EquipmentFormState copyWith({
    Equipment? draft,
    EquipmentFormStatus? status,
    bool? dirty,
    String? Function()? error,
  }) => EquipmentFormState(
    draft: draft ?? this.draft,
    isNew: isNew,
    status: status ?? this.status,
    dirty: dirty ?? this.dirty,
    error: error != null ? error() : this.error,
  );

  @override
  List<Object?> get props => [draft, isNew, status, dirty, error];
}
