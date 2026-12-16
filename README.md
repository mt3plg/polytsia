# Полиця

Кросплатформний застосунок для бронювання спільного обладнання кафедри: каталог камер, проєкторів,
ноутбуків і лабораторної техніки, бронювання на час і облік видачі.

Проєкт виконується в межах лабораторних робіт з дисципліни «Кросплатформне програмування»
(НУ «Львівська політехніка», варіант 28 «Система бронювання обладнання»).

## Стан

**ЛР3** — базова структура застосунку та основні екрани за дизайном ЛР2.

**ЛР4** — інтеграція з Firebase:

- Firebase Auth (email/password): реєстрація з підтвердженням пошти, вхід, відновлення пароля,
  редагування профілю, зміна фото (готовий набір HTTPS-аватарів або власне посилання з переглядом),
  зміна пароля з повторною автентифікацією, вихід і відновлення сеансу;
- уся робота з Firebase Auth — у `AuthRepository` (`lib/core/data/repositories`), екрани знають лише інтерфейс;
- Firebase Analytics: перегляди екранів, вхід/реєстрація, власні події;
- Firebase Crashlytics: фатальні збої та нефатальні помилки (у debug-збірці є тестові кнопки в профілі);
- валідація всіх форм через `Form` і `Validators` (`lib/core/forms`).

**ЛР5** — локальні дані та керування станом:

- решта екранів дизайну: картка обладнання, аркуш бронювання, вкладки й перегляд бронювань,
  сповіщення, розділ лаборанта (обладнання — створення, зміна, видалення; заявки — підтвердити,
  відхилити, видати, прийняти повернення);
- керування станом через BLoC (`flutter_bloc`): кожна функція має теку `bloc/` з подіями, станами
  й блоками; залежності передаються через `RepositoryProvider`;
- репозиторії віддають потоки (`Stream`), як знімки Firestore; поки що дані в пам’яті
  (`lib/core/data/demo_data.dart`);
- `shared_preferences`: налаштування каталогу, обране, push і нагадування, остання пошта,
  а також телефон, група і роль користувача (`lib/core/data/storage`, `LocalProfileRepository`);
- списки на `ListView`, `GridView` і `CustomScrollView` зі слівер-віджетами, пошук, фільтри, сортування.

**ЛР6** — хмарні дані:

- Cloud Firestore: колекції `users`, `categories`, `equipment`, `bookings`, `notifications`
  (поля — як в об’єктах даних ЛР2); репозиторії `lib/core/data/repositories/firestore`;
  бронювання створюється транзакцією, яка блокує документ обладнання (`bookingRev`) і не пропускає
  перетинів; офлайн-кеш Firestore увімкнений;
- правила доступу `firestore.rules` і `storage.rules` (роль з `users/{uid}`, каталог і заявки — лише лаборант);
- Firebase Storage: фото профілю й обладнання з камери або галереї (`image_picker`), стиснення до
  1600 px і мініатюра 400 px (`image`), посилання зберігаються в документі, мініатюри кешуються
  (`cached_network_image`); `MediaRepository`;
- створення і редагування через BLoC: `EquipmentFormBloc`, `ProfileBloc`, `RegisterBloc`, `RequestsBloc`;
- сканування (`mobile_scanner`): штрихкод інвентарної бірки в каталозі, QR-код бронювання під час видачі;
- `shared_preferences` лишився для налаштувань цього пристрою (сортування, обране, остання пошта).

Роль «Лаборант» обирається під час реєстрації й відкриває розділ «Адміністрування» в профілі.

## Структура

```
lib/
├── main.dart                 точка входу, ініціалізація Firebase
├── firebase_options.dart     згенеровано flutterfire configure
├── app/                      MaterialApp, маршрути, залежності, глобальні блоки
├── core/
│   ├── theme/                кольори, відступи, типографіка
│   ├── widgets/              повторно використовувані віджети
│   ├── data/
│   │   ├── models/           моделі (Equatable)
│   │   ├── repositories/     інтерфейси, реалізації в пам’яті (тести) і firestore/ (Cloud Firestore)
│   │   ├── storage/          SharedPreferences
│   │   └── demo_data.dart    стартові дані (seed для Firestore і тести)
│   ├── services/             Analytics, Crashlytics, годинник, обробка фото, камера і сканер
│   ├── utils/                дати українською
│   └── forms/                валідатори полів
└── features/                 кожна функція: екрани + bloc/
    ├── auth/                 вхід, реєстрація, відновлення пароля
    ├── shell/                оболонка з панеллю вкладок
    ├── home/                 головний екран
    ├── catalog/              каталог, фільтри, картка обладнання, обране
    ├── bookings/             бронювання: аркуш, вкладки, перегляд
    ├── notifications/        сповіщення
    ├── profile/              профіль, особисті дані, зміна пароля, вибір фото
    ├── scanner/              сканування штрихкодів і QR
    └── admin/                обладнання і заявки для лаборанта
```

## Запуск

```bash
flutter pub get
flutter run --flavor dev -d "iPhone 17"
flutter run --flavor prod -d "iPhone 17"
```

### Середовища dev і prod

| | dev | prod |
|---|---|---|
| Схема Xcode / конфігурації | `dev` / `Debug-dev`, `Release-dev`, `Profile-dev` | `prod` / `*-prod` |
| Bundle ID | `ua.lpnu.polytsia.polytsia.dev` | `ua.lpnu.polytsia.polytsia` |
| Назва та іконка | «Полиця Dev», іконка зі смугою DEV | «Полиця» |
| Firebase | застосунок «polytsia dev (ios)», `ios/config/dev` | «polytsia (ios)», `ios/config/prod` |
| Розділ «Для розробника» | є | немає |

Нативні параметри задають build settings `APP_FLAVOR`, `APP_DISPLAY_NAME`, `PRODUCT_BUNDLE_IDENTIFIER`
і `ASSETCATALOG_COMPILER_APPICON_NAME` у конфігураціях Xcode; фаза «Copy GoogleService-Info.plist»
копіює плист потрібного середовища. Dart-код читає flavor через `appFlavor` (`lib/app/environment.dart`).
Обидва застосунки працюють зі спільним проєктом Firebase і можуть стояти на пристрої одночасно.
Без `--flavor` (тести, IDE) застосунок збирається як prod.

```bash
flutter build ipa --flavor prod
flutter test integration_test/flavor_test.dart --flavor dev -d "iPhone 17"
```

Окремий екран можна відкрити одразу за маршрутом, наприклад:

```bash
flutter run --route /profile/change-password
```

Тести та статичний аналіз:

```bash
flutter test
flutter analyze
```

Наскрізні тести зі справжнім Firebase. `seed_firestore_test` заповнює Firestore стартовими даними
від імені тестових акаунтів (`integration_test/test_accounts.dart`), повторний запуск нічого не дублює:

```bash
flutter test integration_test/seed_firestore_test.dart -d "iPhone 17"
flutter test integration_test/lab6_flow_test.dart -d "iPhone 17"
flutter test integration_test/auth_flow_test.dart -d "iPhone 17"
flutter test integration_test/lab5_flow_test.dart -d "iPhone 17"
```

## CI/CD

`.github/workflows/ios.yml` (GitHub Actions) запускається на push і pull request у `main`:

1. **Аналіз і тести** (Ubuntu): `flutter pub get`, `flutter analyze`, `flutter test`.
2. **Збирання iOS** (macOS) у середовищі `dev`: архів Xcode зі схемою `dev`, ad hoc `.ipa` з
   автоматичним підписом через ключ App Store Connect API, артефакт збірки на 14 днів і доставка
   групі `testers` через Firebase App Distribution. Для pull request і без секретів збирається
   непідписаний `Runner.app`, який теж зберігається як артефакт.

Секрети репозиторію: `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` (ключ App Store Connect API
з роллю Admin), `FIREBASE_SERVICE_ACCOUNT` (JSON сервісного акаунта з роллю
Firebase App Distribution Admin).

## Firebase

Проєкт `polytsia-lpnu`, налаштовано командою `flutterfire configure --platforms=ios`.
Спосіб входу, правила Firestore і Storage описано у `firebase.json` і застосовуються командою
`firebase deploy --only auth,firestore,storage`.
Firebase Storage працює на плані Blaze. Правила Storage читають роль з Firestore, тому сервісу Storage
один раз видається доступ до Firestore (вікно «Grant access» під час публікації правил у консолі).
`lib/firebase_options*.dart` і `ios/config/*/GoogleService-Info.plist` містять лише публічні
ідентифікатори клієнта.

## Ресурси

Іконки інтерфейсу — [Lucide](https://lucide.dev) (ліцензія ISC, `assets/icons/LICENSE`).
Ілюстрації обладнання та логотип — власні.
