import 'package:equatable/equatable.dart';
import 'package:flutter/painting.dart';

import 'media_file.dart';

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
    this.responsible = '',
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

  // файл з assets/illustrations: обкладинка, поки немає справжніх фото
  final String illustration;
  final Color background;

  // місце видачі
  final String room;

  // короткі характеристики одним рядком
  final String summary;

  // що йде в комплекті
  final List<String> kit;

  // справжні фото з камери чи галереї (firebase storage), перше — обкладинка в каталозі
  final List<MediaFile> photos;

  // відповідальна особа — лаборант, який останнім вніс зміни
  final String responsible;

  // максимальний термін бронювання, діб
  final int maxDays;

  // заявку спершу підтверджує лаборант
  final bool requiresApproval;
  final String condition;
  final EquipmentState state;
  final DateTime? serviceUntil;

  MediaFile? get cover => photos.isEmpty ? null : photos.first;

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
    List<MediaFile>? photos,
    String? responsible,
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
    responsible: responsible ?? this.responsible,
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
    responsible,
    maxDays,
    requiresApproval,
    condition,
    state,
    serviceUntil,
  ];
}
