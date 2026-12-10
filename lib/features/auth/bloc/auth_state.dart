part of 'auth_bloc.dart';

enum AuthStatus { authenticated, unauthenticated }

class AuthState extends Equatable {
  const AuthState._(this.status, this.user);

  const AuthState.authenticated(AppUser user) : this._(AuthStatus.authenticated, user);

  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated, null);

  factory AuthState.fromUser(AppUser? user) =>
      user == null ? const AuthState.unauthenticated() : AuthState.authenticated(user);

  final AuthStatus status;
  final AppUser? user;

  bool get isSignedIn => status == AuthStatus.authenticated;

  @override
  List<Object?> get props => [status, user];
}
