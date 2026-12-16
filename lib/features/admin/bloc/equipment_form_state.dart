part of 'equipment_form_bloc.dart';

enum EquipmentFormStatus { editing, saving, saved, deleting, deleted }

// фото у формі: уже в сховищі або щойно вибране на пристрої
class FormPhoto extends Equatable {
  const FormPhoto.remote(MediaFile this.remote) : localPath = null;

  const FormPhoto.local(String this.localPath) : remote = null;

  final MediaFile? remote;
  final String? localPath;

  bool get isLocal => localPath != null;

  // що показувати в мініатюрі: файл на пристрої або посилання на сховище
  String get preview => localPath ?? remote!.thumbUrl;

  @override
  List<Object?> get props => [remote, localPath];
}

class EquipmentFormState extends Equatable {
  const EquipmentFormState({
    required this.draft,
    required this.isNew,
    this.photos = const [],
    this.removed = const [],
    this.status = EquipmentFormStatus.editing,
    this.dirty = false,
    this.error,
  });

  factory EquipmentFormState.initial(Equipment? initial) => EquipmentFormState(
    draft: initial ?? blank,
    isNew: initial == null,
    photos: [for (final p in initial?.photos ?? const <MediaFile>[]) FormPhoto.remote(p)],
  );

  // заготовка нової речі
  static const blank = Equipment(
    id: '',
    name: '',
    category: '',
    code: '',
    illustration: 'camera',
    background: AppColors.sky,
    room: '',
  );

  final Equipment draft;
  final bool isNew;

  // фото в порядку показу, перше — обкладинка
  final List<FormPhoto> photos;

  // прибрані фото, які після збереження треба видалити зі сховища
  final List<MediaFile> removed;
  final EquipmentFormStatus status;

  // є незбережені зміни — перед закриттям перепитаємо
  final bool dirty;
  final String? error;

  bool get busy => status == EquipmentFormStatus.saving || status == EquipmentFormStatus.deleting;

  bool get canAddPhoto => photos.length < Equipment.maxPhotos;

  EquipmentFormState copyWith({
    Equipment? draft,
    List<FormPhoto>? photos,
    List<MediaFile>? removed,
    EquipmentFormStatus? status,
    bool? dirty,
    String? Function()? error,
  }) => EquipmentFormState(
    draft: draft ?? this.draft,
    isNew: isNew,
    photos: photos ?? this.photos,
    removed: removed ?? this.removed,
    status: status ?? this.status,
    dirty: dirty ?? this.dirty,
    error: error != null ? error() : this.error,
  );

  @override
  List<Object?> get props => [draft, isNew, photos, removed, status, dirty, error];
}
