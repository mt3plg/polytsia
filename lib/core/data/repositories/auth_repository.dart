import '../models/models.dart';

// помилка з текстом, який можна одразу показати людині
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code = 'unknown'});

  final String message;
  final String code;

  // firebase хоче свіжий вхід перед зміною пароля
  bool get needsRelogin => code == 'requires-recent-login' || code == 'user-token-expired';

  @override
  String toString() => 'AuthFailure($code): $message';
}

// все про вхід і акаунт. екрани знають тільки цей інтерфейс, не firebase
abstract interface class AuthRepository {
  AppUser? get currentUser;

  // спрацьовує на вхід, вихід і зміну імені/фото
  Stream<AppUser?> userChanges();

  Future<void> signUp({required String fullName, required String email, required String password, String? photoUrl});

  Future<void> signIn({required String email, required String password});

  Future<void> sendPasswordReset({required String email});

  // false — пошту вже підтверджено, лист не потрібен
  Future<bool> sendEmailVerification();

  // підтягнути свіжі дані акаунта (наприклад, після підтвердження пошти)
  Future<void> refresh();

  Future<void> updateProfile({required String fullName, String? photoUrl});

  Future<void> changePassword({required String currentPassword, required String newPassword});

  Future<void> signOut();
}
