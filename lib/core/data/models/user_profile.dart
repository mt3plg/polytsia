import 'package:equatable/equatable.dart';

import 'media_file.dart';

enum UserRole {
  student('Студент'),
  teacher('Викладач'),
  labAssistant('Лаборант');

  const UserRole(this.label);

  final String label;

  static UserRole fromName(String? name) =>
      UserRole.values.firstWhere((r) => r.name == name, orElse: () => UserRole.student);
}

// документ users/{uid}: усе про користувача зі специфікації лр2.
// ім’я, пошта і фото дублюються з firebase auth, щоб профіль був цілісним записом у базі
class UserProfile extends Equatable {
  const UserProfile({
    this.fullName = '',
    this.email = '',
    this.phone = '',
    this.group = '',
    this.role = UserRole.student,
    this.photo,
    this.pushEnabled = true,
    this.createdAt,
  });

  final String fullName;
  final String email;
  final String phone;
  final String group;
  final UserRole role;

  // фото профілю у storage
  final MediaFile? photo;

  // налаштування сповіщень
  final bool pushEnabled;

  // дата реєстрації
  final DateTime? createdAt;

  // розділ «Адміністрування» бачить лише лаборант
  bool get isAdmin => role == UserRole.labAssistant;

  UserProfile copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? group,
    UserRole? role,
    MediaFile? Function()? photo,
    bool? pushEnabled,
    DateTime? createdAt,
  }) => UserProfile(
    fullName: fullName ?? this.fullName,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    group: group ?? this.group,
    role: role ?? this.role,
    photo: photo != null ? photo() : this.photo,
    pushEnabled: pushEnabled ?? this.pushEnabled,
    createdAt: createdAt ?? this.createdAt,
  );

  // однакова форма для firestore і для json у тестах; дату кожне сховище перетворює саме
  Map<String, Object?> toMap() => {
    'fullName': fullName,
    'email': email,
    'phone': phone,
    'group': group,
    'role': role.name,
    'photo': photo?.toMap(),
    'pushEnabled': pushEnabled,
  };

  factory UserProfile.fromMap(Map<String, Object?> map, {DateTime? createdAt}) => UserProfile(
    fullName: map['fullName'] as String? ?? '',
    email: map['email'] as String? ?? '',
    phone: map['phone'] as String? ?? '',
    group: map['group'] as String? ?? '',
    role: UserRole.fromName(map['role'] as String?),
    photo: MediaFile.fromMap(map['photo']),
    pushEnabled: map['pushEnabled'] as bool? ?? true,
    createdAt: createdAt,
  );

  Map<String, Object?> toJson() => {...toMap(), 'createdAt': createdAt?.toIso8601String()};

  factory UserProfile.fromJson(Map<String, Object?> json) =>
      UserProfile.fromMap(json, createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''));

  @override
  List<Object?> get props => [fullName, email, phone, group, role, photo, pushEnabled, createdAt];
}
