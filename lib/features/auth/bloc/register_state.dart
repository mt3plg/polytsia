part of 'register_bloc.dart';

enum RegisterStatus { editing, loading, success, failure }

class RegisterState extends Equatable {
  const RegisterState({
    this.status = RegisterStatus.editing,
    this.role = UserRole.student,
    this.photoPath,
    this.agreed = true,
    this.error,
    this.email = '',
    this.warning,
  });

  final RegisterStatus status;
  final UserRole role;
  // фото з камери чи галереї, у сховище піде після створення акаунта
  final String? photoPath;
  final bool agreed;
  final String? error;

  // куди пішов лист підтвердження
  final String email;

  // акаунт створено, але щось другорядне не вдалося (наприклад, фото)
  final String? warning;

  RegisterState copyWith({
    RegisterStatus? status,
    UserRole? role,
    String? Function()? photoPath,
    bool? agreed,
    String? Function()? error,
    String? email,
    String? warning,
  }) => RegisterState(
    status: status ?? this.status,
    role: role ?? this.role,
    photoPath: photoPath != null ? photoPath() : this.photoPath,
    agreed: agreed ?? this.agreed,
    error: error != null ? error() : this.error,
    email: email ?? this.email,
    warning: warning ?? this.warning,
  );

  @override
  List<Object?> get props => [status, role, photoPath, agreed, error, email, warning];
}
