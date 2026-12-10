part of 'profile_bloc.dart';

sealed class ProfileEvent {
  const ProfileEvent();
}

// увійшов інший користувач (або null — вийшли): завантажуємо його профіль і стежимо за змінами
final class ProfileUserChanged extends ProfileEvent {
  const ProfileUserChanged(this.user);

  final AppUser? user;
}

final class ProfileSaveRequested extends ProfileEvent {
  const ProfileSaveRequested({required this.fullName, required this.phone, required this.group, this.photoUrl});

  final String fullName;
  final String phone;
  final String group;
  final String? photoUrl;
}
