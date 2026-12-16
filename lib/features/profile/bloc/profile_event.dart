part of 'profile_bloc.dart';

sealed class ProfileEvent {
  const ProfileEvent();
}

// увійшов інший користувач (або null — вийшли): завантажуємо його профіль і стежимо за змінами
final class ProfileUserChanged extends ProfileEvent {
  const ProfileUserChanged(this.user);

  final AppUser? user;
}

// збереження особистих даних; фото змінюється лише якщо його вибрали або прибрали
final class ProfileSaveRequested extends ProfileEvent {
  const ProfileSaveRequested({
    required this.fullName,
    required this.phone,
    required this.group,
    this.newPhotoPath,
    this.removePhoto = false,
  });

  final String fullName;
  final String phone;
  final String group;

  // нове фото з камери чи галереї (шлях на пристрої)
  final String? newPhotoPath;
  final bool removePhoto;
}
