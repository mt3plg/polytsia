part of 'auth_bloc.dart';

sealed class AuthEvent {
  const AuthEvent();
}

// почати стежити за сеансом (додається одразу після створення блоку)
final class AuthSubscriptionRequested extends AuthEvent {
  const AuthSubscriptionRequested();
}

final class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}
