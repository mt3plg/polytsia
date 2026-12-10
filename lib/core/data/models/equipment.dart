import 'package:equatable/equatable.dart';
import 'package:flutter/painting.dart';

// стан самої речі, незалежно від бронювань
enum EquipmentState {
  available('Доступно'),
  service('Сервіс'),
  decommissioned('Списано');

  const EquipmentState(this.label);

  final String label;
}

// річ з каталогу
class Equipment extends Equatable {
  const Equipment({
    required this.id,
    required this.name,
    required this.category,
    required this.code,
    required this.illustration,
    required this.background,
    required this.room,
    this.summary = '',
    this.kit = const [],
    this.photos = const [],
    this.maxDays = 3,
    this.requiresApproval = true,
    this.condition = 'Відмінний',
    this.state = EquipmentState.available,
    this.serviceUntil,
  });

  // скільки фото можна додати до однієї речі
  static const maxPhotos = 5;

  final String id;
  final String name;
  final String category;

  // інвентарний номер, типу ФТ-0142
  final String code;

  // файл з assets/illustrations
  final String illustration;
  final Color background;

  // місце видачі
  final String room;

  // короткі характеристики одним рядком
  final String summary;

  // що йде в комплекті
  final List<String> kit;

  // фото поки що — кольорові підкладки під ілюстрацію, справжні знімки будуть у storage
  final List<Color> photos;

  // максимальний термін бронювання, діб
  final int maxDays;

  // заявку спершу підтверджує лаборант
  final bool requiresApproval;
  final String condition;
  final EquipmentState state;
  final DateTime? serviceUntil;

  List<Color> get gallery => photos.isEmpty ? [background] : photos;

  Equipment copyWith({
    String? id,
    String? name,
    String? category,
    String? code,
    String? illustration,
    Color? background,
    String? room,
    String? summary,
    List<String>? kit,
    List<Color>? photos,
    int? maxDays,
    bool? requiresApproval,
    String? condition,
    EquipmentState? state,
    DateTime? Function()? serviceUntil,
  }) => Equipment(
    id: id ?? this.id,
    name: name ?? this.name,
    category: category ?? this.category,
    code: code ?? this.code,
    illustration: illustration ?? this.illustration,
    background: background ?? this.background,
    room: room ?? this.room,
    summary: summary ?? this.summary,
    kit: kit ?? this.kit,
    photos: photos ?? this.photos,
    maxDays: maxDays ?? this.maxDays,
    requiresApproval: requiresApproval ?? this.requiresApproval,
    condition: condition ?? this.condition,
    state: state ?? this.state,
    serviceUntil: serviceUntil != null ? serviceUntil() : this.serviceUntil,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    category,
    code,
    illustration,
    background,
    room,
    summary,
    kit,
    photos,
    maxDays,
    requiresApproval,
    condition,
    state,
    serviceUntil,
  ];
}
