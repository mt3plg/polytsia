import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

// профіль користувача (документ users/{uid}): телефон, група, роль, фото, налаштування сповіщень
abstract interface class ProfileRepository {
  // поточний профіль і всі наступні зміни
  Stream<UserProfile> watch(String uid);

  Future<UserProfile> load(String uid);

  Future<void> save(String uid, UserProfile profile);

  Future<void> delete(String uid);
}

// профіль на пристрої (лр5): один json-рядок під ключем profile.<uid>. лишився для тестів і роботи без мережі
class LocalProfileRepository implements ProfileRepository {
  LocalProfileRepository(this._prefs);

  final SharedPreferences _prefs;
  final _changes = StreamController<(String, UserProfile)>.broadcast(sync: true);

  static String _key(String uid) => 'profile.$uid';

  @override
  Future<UserProfile> load(String uid) async {
    final raw = _prefs.getString(_key(uid));
    if (raw == null) return const UserProfile();
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on FormatException {
      // зіпсований запис не має ламати профіль — повертаємо порожній
      return const UserProfile();
    }
  }

  @override
  Future<void> save(String uid, UserProfile profile) async {
    await _prefs.setString(_key(uid), jsonEncode(profile.toJson()));
    _changes.add((uid, profile));
  }

  @override
  Future<void> delete(String uid) => _prefs.remove(_key(uid));

  @override
  Stream<UserProfile> watch(String uid) {
    StreamSubscription<UserProfile>? sub;
    late final StreamController<UserProfile> out;
    out = StreamController<UserProfile>(
      onListen: () {
        var changed = false;
        // спершу підписуємось на зміни, потім читаємо: збереження під час читання не загубиться
        sub = _changes.stream.where((c) => c.$1 == uid).map((c) => c.$2).listen((p) {
          changed = true;
          out.add(p);
        });
        load(uid).then((p) {
          if (!changed && !out.isClosed) out.add(p);
        });
      },
      onCancel: () {
        sub?.cancel();
      },
    );
    return out.stream;
  }
}
