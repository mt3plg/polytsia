import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

import '../models/models.dart';
import 'auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance {
    // листи для скидання пароля і підтвердження українською
    _auth.setLanguageCode('uk');
  }

  final FirebaseAuth _auth;

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  @override
  Stream<AppUser?> userChanges() => _auth.userChanges().map(_map);

  @override
  Future<void> signUp({required String fullName, required String email, required String password, String? photoUrl}) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
        final user = cred.user!;
        await user.updateDisplayName(fullName.trim());
        if (photoUrl != null) await user.updatePhotoURL(photoUrl);
        // акаунт уже створено, тож якщо лист не пішов — не валимо реєстрацію,
        // його можна надіслати ще раз з профілю
        try {
          await user.sendEmailVerification();
        } on FirebaseAuthException catch (e, st) {
          await FirebaseCrashlytics.instance.recordError(e, st, reason: 'verification email', fatal: false);
        }
        await user.reload();
      });

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(() => _auth.signInWithEmailAndPassword(email: email.trim(), password: password));

  @override
  Future<void> sendPasswordReset({required String email}) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<bool> sendEmailVerification() async {
    var sent = false;
    await _guard(() async {
      final user = _requireUser();
      // користувач міг уже перейти за посиланням, а застосунок про це ще не знає
      await user.reload();
      if (_auth.currentUser?.emailVerified ?? false) return;
      await user.sendEmailVerification();
      sent = true;
    });
    return sent;
  }

  @override
  Future<void> refresh() async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      // reload сам повідомляє userChanges, тож екрани оновляться
      await user.reload();
    } on FirebaseAuthException catch (e) {
      // акаунт видалили або вимкнули — firebase уже не впустить, виходимо
      if (e.code == 'user-not-found' || e.code == 'user-disabled' || e.code == 'user-token-expired') {
        await _auth.signOut();
      }
    } catch (_) {
      // без мережі просто лишаємо старі дані
    }
  }

  @override
  Future<void> updateProfile({required String fullName, String? photoUrl}) => _guard(() async {
    final user = _requireUser();
    await user.updateDisplayName(fullName.trim());
    if (photoUrl != user.photoURL) await user.updatePhotoURL(photoUrl);
    await user.reload();
  });

  @override
  Future<void> changePassword({required String currentPassword, required String newPassword}) => _guard(() async {
    final user = _requireUser();
    // спершу підтверджуємо що це точно власник, інакше firebase кине requires-recent-login
    final cred = EmailAuthProvider.credential(email: user.email!, password: currentPassword);
    await user.reauthenticateWithCredential(cred);
    await user.updatePassword(newPassword);
  });

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) throw const AuthFailure('Сеанс завершився. Увійдіть знову.', code: 'requires-recent-login');
    return user;
  }

  static AppUser? _map(User? u) => u == null
      ? null
      : AppUser(
          uid: u.uid,
          email: u.email ?? '',
          displayName: u.displayName,
          photoUrl: u.photoURL,
          emailVerified: u.emailVerified,
        );

  // переводимо помилки firebase у зрозумілі повідомлення
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e.code), code: e.code);
    } catch (e, st) {
      // щось несподіване: пишемо в crashlytics як нефатальну
      await FirebaseCrashlytics.instance.recordError(e, st, reason: 'auth repository', fatal: false);
      throw const AuthFailure('Щось пішло не так. Спробуйте ще раз.');
    }
  }

  static String _message(String code) => switch (code) {
    'invalid-credential' || 'wrong-password' || 'user-not-found' => 'Неправильна пошта або пароль.',
    'invalid-email' => 'Пошта має неправильний формат.',
    'user-disabled' => 'Цей акаунт заблоковано. Зверніться до лаборанта.',
    'email-already-in-use' => 'Акаунт з такою поштою вже існує.',
    'weak-password' => 'Пароль надто простий.',
    'too-many-requests' => 'Забагато спроб. Зачекайте кілька хвилин.',
    'network-request-failed' => 'Немає з’єднання з інтернетом.',
    'requires-recent-login' || 'user-token-expired' => 'З міркувань безпеки увійдіть знову.',
    'operation-not-allowed' => 'Цей спосіб входу вимкнено.',
    _ => 'Не вдалося виконати дію ($code).',
  };
}
