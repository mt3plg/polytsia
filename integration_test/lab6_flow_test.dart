import 'dart:io';
import 'dart:typed_data';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:polytsia/app/app.dart';
import 'package:polytsia/app/dependencies.dart';
import 'package:polytsia/core/data/repositories/firebase_auth_repository.dart';
import 'package:polytsia/core/services/analytics_service.dart';
import 'package:polytsia/core/services/crash_reporter.dart';
import 'package:polytsia/core/services/photo_source.dart';
import 'package:polytsia/core/theme/app_colors.dart';
import 'package:polytsia/firebase_options.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';
import 'test_accounts.dart';

// лабораторна 6: дані з cloud firestore, створення й редагування через блоки,
// фото у firebase storage. перед запуском — seed_firestore_test.dart.
// flutter test integration_test/lab6_flow_test.dart -d <simulator>

// системний вибір фото тест не відкриє, тому «галерея» тут малює зображення сама:
// ілюстрацію обладнання на кольоровому тлі або аватарку з ініціалами
class _TestPhotos implements PhotoSource {
  final queue = <Future<String> Function()>[];

  @override
  Future<String?> pick(PhotoOrigin origin) async => queue.isEmpty ? null : queue.removeAt(0)();
}

Future<String> _save(ui.Image image, String name) async {
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File('${Directory.systemTemp.path}/$name.png');
  await file.writeAsBytes(png!.buffer.asUint8List());
  return file.path;
}

// «предметне фото»: ілюстрація на столі з тінню і зерном, щоб відрізнялась від плаского малюнка
Future<String> _equipmentPhoto(String kind) async {
  final info = await vg.loadPicture(SvgAssetLoader('assets/illustrations/$kind.svg'), null);
  const size = 1800.0;
  const full = Rect.fromLTWH(0, 0, size, size);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(
      full,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF6F7C8A), Color(0xFFB9C2CB), Color(0xFF8A6A4F), Color(0xFF5E4533)],
          stops: [0, 0.58, 0.6, 1],
        ).createShader(full),
    )
    ..drawOval(
      Rect.fromCenter(center: const Offset(size / 2, size * 0.74), width: size * 0.7, height: size * 0.09),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40),
    );
  final scale = size * 0.56 / math.max(info.size.width, info.size.height);
  canvas
    ..save()
    ..translate(size / 2, size * 0.5)
    ..rotate(-0.08)
    ..scale(scale)
    ..translate(-info.size.width / 2, -info.size.height / 2)
    ..drawPicture(info.picture)
    ..restore();
  final random = math.Random(6);
  for (final shade in [Colors.white, Colors.black]) {
    canvas.drawRawPoints(
      ui.PointMode.points,
      Float32List.fromList([for (var i = 0; i < 240000; i++) random.nextDouble() * size]),
      Paint()
        ..color = shade.withValues(alpha: 0.10)
        ..strokeWidth = 2,
    );
  }
  final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
  return _save(image, 'equipment_$kind');
}

Future<String> _avatar(String initials) async {
  const size = 1200.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(const Rect.fromLTWH(0, 0, size, size), Paint()..color = AppColors.ink)
    ..drawCircle(const Offset(size / 2, size / 2), size * 0.42, Paint()..color = AppColors.accent);
  final text = TextPainter(
    text: TextSpan(
      text: initials,
      style: const TextStyle(color: Colors.white, fontSize: 380, fontWeight: FontWeight.w800),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  text.paint(canvas, Offset((size - text.width) / 2, (size - text.height) / 2));
  final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
  return _save(image, 'avatar');
}

// auth_flow_test змінює пароль студента — повертаємо стандартний, щоб увійти через екран
Future<void> _resetPassword(TestPerson who) async {
  final auth = FirebaseAuth.instance;
  for (final pass in testPasswords) {
    try {
      final user = (await auth.signInWithEmailAndPassword(email: who.email, password: pass)).user!;
      if (pass != testPassword) await user.updatePassword(testPassword);
      break;
    } on FirebaseAuthException {
      continue;
    }
  }
  await auth.signOut();
}

// попередні запуски цього тесту лишили заявку на Dell і фото Canon — прибираємо, щоб знімки були чисті
Future<void> _cleanUp() async {
  final auth = FirebaseAuth.instance;
  final db = FirebaseFirestore.instance;

  await auth.signInWithEmailAndPassword(email: studentAccount.email, password: testPassword);
  final uid = auth.currentUser!.uid;
  final mine = await db.collection('bookings').where('userId', isEqualTo: uid).get();
  final old = [
    for (final d in mine.docs)
      if (d['equipmentId'] == 'dell-xps' && d['note'] == 'Підготовка до захисту') d.id,
  ];
  final notes = await db.collection('notifications').where('userId', isEqualTo: uid).get();
  for (final n in notes.docs) {
    if (old.contains(n.data()['bookingId'])) await n.reference.delete();
  }
  for (final id in old) {
    await db.collection('bookings').doc(id).delete();
  }
  await auth.signOut();

  await auth.signInWithEmailAndPassword(email: labAccount.email, password: testPassword);
  final canon = db.collection('equipment').doc('canon-r6');
  final photos = ((await canon.get()).data()?['photos'] as List?) ?? const [];
  for (final p in photos.cast<Map<String, dynamic>>()) {
    for (final path in [p['path'], p['thumbPath']].whereType<String>()) {
      await FirebaseStorage.instance.ref(path).delete().catchError((Object _) {});
    }
  }
  await canon.update({'photos': <Object>[]});
  await auth.signOut();
}

Future<void> _pause(WidgetTester tester, [int seconds = 1]) async {
  await Future<void>.delayed(Duration(seconds: seconds));
  await settle(tester);
}

Future<void> _top(WidgetTester tester, [double by = 3000]) async {
  await tester.drag(vertical.last, Offset(0, by));
  await _pause(tester);
}

Future<void> _signIn(WidgetTester tester, TestPerson who) async {
  await type(tester, 0, who.email);
  await type(tester, 1, testPassword);
  await tap(tester, find.text('Увійти'));
  await waitFor(tester, find.text('Привіт, ${who.name.split(' ').first}'));
  await _pause(tester, 2);
}

Future<void> _signOut(WidgetTester tester) async {
  await tap(tester, find.text('Профіль').last);
  await _top(tester, -3000);
  await tap(tester, find.text('Вийти'));
  await waitFor(tester, find.text('Спільне обладнання'));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('лр6: firestore, блоки, firebase storage', (tester) async {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    await _resetPassword(studentAccount);
    await _resetPassword(labAccount);
    await _cleanUp();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    final photos = _TestPhotos();

    await tester.pumpWidget(
      PolytsiaApp(
        deps: AppDependencies.firebase(
          auth: FirebaseAuthRepository(),
          prefs: prefs,
          photoSource: photos,
          analytics: AnalyticsService(FirebaseAnalytics.instance),
          crashReporter: CrashReporter(FirebaseCrashlytics.instance),
        ),
      ),
    );
    await settle(tester);

    // студент: усі списки приходять з firestore
    await _signIn(tester, studentAccount);
    await shot(tester, 'S01_home');
    await tap(tester, find.text('Каталог').last);
    await _pause(tester);
    await shot(tester, 'S02_catalog');
    await tap(tester, find.text('Canon EOS R6'));
    await _pause(tester);
    await shot(tester, 'S03_equipment_detail');
    await back(tester);

    // нове бронювання: транзакція у firestore
    await tap(tester, find.text('Dell XPS 13'));
    await tap(tester, find.text('Забронювати'));
    await _pause(tester);
    final day = DateTime.now().add(const Duration(days: 5));
    await tester.tap(find.text('${day.day}').last);
    await settle(tester);
    await tap(tester, find.text('Курсова'));
    await tester.enterText(find.byType(TextField).last, 'Підготовка до захисту');
    FocusManager.instance.primaryFocus?.unfocus();
    await _top(tester, 500);
    await shot(tester, 'S04_booking_create');
    await tap(tester, find.textContaining('Підтвердити ·'));
    await waitFor(tester, find.textContaining('Заявку надіслано'));
    await shot(tester, 'S05_booking_created');
    await back(tester);

    await tap(tester, find.text('Бронювання').last);
    await _pause(tester);
    await shot(tester, 'S06_bookings');
    await tap(tester, find.text('Майбутні'));
    await _pause(tester);
    await shot(tester, 'S07_bookings_upcoming');

    await tap(tester, find.text('Головна').last);
    await tap(tester, find.byTooltip(RegExp('^Сповіщення')));
    await _pause(tester);
    await shot(tester, 'S08_notifications');
    await back(tester);

    // фото профілю: камера чи галерея → стиснення → firebase storage → посилання в users/{uid}
    await tap(tester, find.text('Профіль').last);
    await _pause(tester);
    // пропуск з іменем відкриває «Особисті дані»
    await tap(tester, find.textContaining('Олександр').first);
    await type(tester, 0, studentAccount.name);
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(tester);
    await tap(tester, find.text('Змінити фото'), delta: -250);
    await _pause(tester);
    await shot(tester, 'S09_photo_sheet');
    photos.queue.add(() => _avatar('ОК'));
    await tap(tester, find.text('Вибрати з галереї'));
    await _pause(tester);
    await _top(tester);
    await shot(tester, 'S10_profile_photo_picked');
    await tap(tester, find.text('Зберегти'));
    await waitFor(tester, find.text('Дані збережено'), seconds: 40);
    await tap(tester, find.text('Добре'));
    await _pause(tester, 3);
    await shot(tester, 'S11_profile_with_photo');
    await _signOut(tester);

    // лаборант: фото обладнання і рішення по заявках
    await _signIn(tester, labAccount);
    await tap(tester, find.text('Профіль').last);
    await tap(tester, find.text('Обладнання'));
    await _pause(tester);
    await shot(tester, 'S12_admin_equipment');
    await tap(tester, find.text('Canon EOS R6'));
    await _pause(tester);
    photos.queue.add(() => _equipmentPhoto('camera'));
    await tap(tester, find.text('Додати'), delta: -250);
    await _pause(tester);
    await shot(tester, 'S13_equipment_photo_sheet');
    await tap(tester, find.text('Вибрати з галереї'));
    await _pause(tester);
    await _top(tester);
    await shot(tester, 'S14_equipment_photo_added');
    await tap(tester, find.byTooltip('Зберегти'));
    await waitFor(tester, find.text('Зміни збережено'), seconds: 40);
    await back(tester);

    await tap(tester, find.text('Каталог').last);
    await tap(tester, find.text('Canon EOS R6'));
    await _pause(tester, 4);
    await shot(tester, 'S15_equipment_detail_photo');
    await back(tester);
    await _top(tester);
    await _pause(tester, 2);
    await shot(tester, 'S16_catalog_thumbnail');

    await tap(tester, find.text('Профіль').last);
    await tap(tester, find.text('Заявки'));
    await _pause(tester);
    await shot(tester, 'S17_requests');
    await tap(tester, find.text('Підтвердити').first);
    await _pause(tester, 2);
    await tap(tester, find.text('Підтверджені'));
    await _pause(tester);
    await shot(tester, 'S18_requests_confirmed');
    await back(tester);
    await _signOut(tester);
  });
}
