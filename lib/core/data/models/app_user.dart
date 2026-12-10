import 'package:equatable/equatable.dart';

// користувач з firebase auth, лише те що там зберігається
class AppUser extends Equatable {
  const AppUser({required this.uid, required this.email, this.displayName, this.photoUrl, this.emailVerified = false});

  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final bool emailVerified;

  // якщо імені нема, беремо початок пошти
  String get name => (displayName?.trim().isNotEmpty ?? false) ? displayName!.trim() : email.split('@').first;

  // номер пропуску — перші символи uid
  String get passId => 'ID ${uid.substring(0, uid.length < 8 ? uid.length : 8).toUpperCase()}';

  String get firstName => name.split(' ').first;

  String get initials {
    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2);
    return parts.map((p) => p[0].toUpperCase()).join();
  }

  @override
  List<Object?> get props => [uid, email, displayName, photoUrl, emailVerified];
}
