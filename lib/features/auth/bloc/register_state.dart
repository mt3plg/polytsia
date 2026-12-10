part of 'register_bloc.dart';

enum RegisterStatus { editing, loading, success, failure }

class RegisterState extends Equatable {
  const RegisterState({
    this.status = RegisterStatus.editing,
    this.role = UserRole.student,
    this.photoUrl,
    this.agreed = true,
    this.error,
    this.email = '',
  });

  final RegisterStatus status;
  final UserRole role;
  final String? photoUrl;
  final bool agreed;
  final String? error;

  // куди пішов лист підтвердження
  final String email;

  RegisterState copyWith({
    RegisterStatus? status,
    UserRole? role,
    String? Function()? photoUrl,
    bool? agreed,
    String? Function()? error,
    String? email,
  }) => RegisterState(
    status: status ?? this.status,
    role: role ?? this.role,
    photoUrl: photoUrl != null ? photoUrl() : this.photoUrl,
    agreed: agreed ?? this.agreed,
    error: error != null ? error() : this.error,
    email: email ?? this.email,
  );

  @override
  List<Object?> get props => [status, role, photoUrl, agreed, error, email];
}
