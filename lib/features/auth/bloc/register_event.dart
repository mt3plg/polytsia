part of 'register_bloc.dart';

sealed class RegisterEvent {
  const RegisterEvent();
}

final class RegisterRoleSelected extends RegisterEvent {
  const RegisterRoleSelected(this.role);

  final UserRole role;
}

final class RegisterPhotoChanged extends RegisterEvent {
  const RegisterPhotoChanged(this.photoPath);

  final String? photoPath;
}

final class RegisterAgreementToggled extends RegisterEvent {
  const RegisterAgreementToggled();
}

// текстові поля вже перевірила форма, сюди приходять чисті дані
final class RegisterSubmitted extends RegisterEvent {
  const RegisterSubmitted({required this.fullName, required this.email, required this.phone, required this.password});

  final String fullName;
  final String email;
  final String phone;
  final String password;
}
