import 'package:shared_preferences/shared_preferences.dart';

// як сортувати каталог
enum CatalogSort {
  name('За назвою'),
  category('За категорією'),
  freeFirst('Спочатку вільні');

  const CatalogSort(this.label);

  final String label;
}

// налаштування, які мають пережити перезапуск. shared_preferences тримає лише прості типи,
// тому все тут — рядки, bool і списки рядків під зрозумілими ключами
class PreferencesStore {
  PreferencesStore(this._prefs);

  final SharedPreferences _prefs;

  static const _lastEmail = 'auth.last_email';
  static const _catalogSort = 'catalog.sort';
  static const _onlyAvailable = 'catalog.only_available';
  static String _favorites(String uid) => 'favorites.$uid';
  static String _push(String uid) => 'notifications.push.$uid';
  static String _remind(String uid) => 'bookings.remind.$uid';

  // остання пошта, з якою входили — підставляємо на екрані входу
  String? get lastEmail => _prefs.getString(_lastEmail);

  Future<void> setLastEmail(String email) => _prefs.setString(_lastEmail, email.trim());

  CatalogSort get catalogSort =>
      CatalogSort.values.firstWhere((s) => s.name == _prefs.getString(_catalogSort), orElse: () => CatalogSort.name);

  Future<void> setCatalogSort(CatalogSort sort) => _prefs.setString(_catalogSort, sort.name);

  bool get onlyAvailable => _prefs.getBool(_onlyAvailable) ?? false;

  Future<void> setOnlyAvailable(bool value) => _prefs.setBool(_onlyAvailable, value);

  // обране — список id обладнання, окремо для кожного акаунта
  Set<String> favorites(String uid) => (_prefs.getStringList(_favorites(uid)) ?? const []).toSet();

  Future<void> setFavorites(String uid, Set<String> ids) => _prefs.setStringList(_favorites(uid), ids.toList());

  bool pushEnabled(String uid) => _prefs.getBool(_push(uid)) ?? true;

  Future<void> setPushEnabled(String uid, bool value) => _prefs.setBool(_push(uid), value);

  // чи вмикати нагадування в новому бронюванні — запам’ятовуємо останній вибір
  bool remindByDefault(String uid) => _prefs.getBool(_remind(uid)) ?? true;

  Future<void> setRemindByDefault(String uid, bool value) => _prefs.setBool(_remind(uid), value);

  // прибрати все, що належить акаунту (наприклад, після видалення)
  Future<void> forget(String uid) async {
    for (final key in [_favorites(uid), _push(uid), _remind(uid)]) {
      await _prefs.remove(key);
    }
  }
}
