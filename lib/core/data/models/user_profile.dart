import 'package:equatable/equatable.dart';

enum UserRole {
  student('Студент'),
  teacher('Викладач'),
  labAssistant('Лаборант');

  const UserRole(this.label);

  final String label;

  static UserRole fromName(String? name) =>
      UserRole.values.firstWhere((r) => r.name == name, orElse: () => UserRole.student);
}

// те, чого firebase auth не зберігає: телефон, група, роль.
// поки лежить на пристрої (shared_preferences), потім переїде в firestore
class UserProfile extends Equatable {
  const UserProfile({this.phone = '', this.group = '', this.role = UserRole.student});

  final String phone;
  final String group;
  final UserRole role;

  // розділ «Адміністрування» бачить лише лаборант
  bool get isAdmin => role == UserRole.labAssistant;

  UserProfile copyWith({String? phone, String? group, UserRole? role}) =>
      UserProfile(phone: phone ?? this.phone, group: group ?? this.group, role: role ?? this.role);

  Map<String, Object?> toJson() => {'phone': phone, 'group': group, 'role': role.name};

  factory UserProfile.fromJson(Map<String, Object?> json) => UserProfile(
    phone: json['phone'] as String? ?? '',
    group: json['group'] as String? ?? '',
    role: UserRole.fromName(json['role'] as String?),
  );

  @override
  List<Object?> get props => [phone, group, role];
}
