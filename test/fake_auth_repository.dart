import 'dart:async';

import 'package:polytsia/core/data/models/models.dart';
import 'package:polytsia/core/data/repositories/auth_repository.dart';

// репозиторій у пам’яті для тестів, без мережі
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AppUser? signedIn}) : _user = signedIn;

  final _controller = StreamController<AppUser?>.broadcast();
  final _passwords = <String, String>{'o.kovalenko@lpnu.ua': 'Polytsia1'};
  AppUser? _user;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> userChanges() => _controller.stream;

  void _emit(AppUser? u) {
    _user = u;
    _controller.add(u);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (_passwords[email.trim()] != password) {
      throw const AuthFailure('Неправильна пошта або пароль.', code: 'invalid-credential');
    }
    _emit(AppUser(uid: 'uid-${email.hashCode.abs()}-test', email: email.trim(), displayName: 'Олександр Коваленко'));
  }

  @override
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
    String? photoUrl,
  }) async {
    if (_passwords.containsKey(email.trim())) {
      throw const AuthFailure('Акаунт з такою поштою вже існує.', code: 'email-already-in-use');
    }
    _passwords[email.trim()] = password;
    _emit(AppUser(uid: 'uid-new-user-test', email: email.trim(), displayName: fullName, photoUrl: photoUrl));
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {}

  @override
  Future<bool> sendEmailVerification() async => true;

  @override
  Future<void> refresh() async {}

  @override
  Future<void> updateProfile({required String fullName, String? photoUrl}) async =>
      _emit(AppUser(uid: _user!.uid, email: _user!.email, displayName: fullName, photoUrl: photoUrl));

  @override
  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    if (_passwords[_user!.email] != currentPassword) {
      throw const AuthFailure('Неправильна пошта або пароль.', code: 'invalid-credential');
    }
    _passwords[_user!.email] = newPassword;
  }

  @override
  Future<void> signOut() async => _emit(null);
}
