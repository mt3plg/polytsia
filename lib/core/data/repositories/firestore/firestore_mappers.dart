import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/painting.dart';

import '../../models/models.dart';
import '../data_failure.dart';

// назви колекцій з розділу «Об’єкти даних» лр2
abstract final class Collections {
  static const users = 'users';
  static const categories = 'categories';
  static const equipment = 'equipment';
  static const bookings = 'bookings';
  static const notifications = 'notifications';
}

typedef Json = Map<String, Object?>;

// перетворення документів firestore на моделі й назад. моделі про firestore не знають
abstract final class FirestoreMappers {
  // поки сервер не проставив serverTimestamp, у локальному знімку там null — моделі мають запасні значення
  static Json data(DocumentSnapshot<Json> doc) => doc.data() ?? const {};

  static DateTime? date(Object? v) => switch (v) {
    Timestamp t => t.toDate(),
    DateTime d => d,
    _ => null,
  };

  static T byName<T extends Enum>(List<T> values, Object? name, T fallback) =>
      values.firstWhere((v) => v.name == name, orElse: () => fallback);

  // --- обладнання ---

  static Equipment equipment(DocumentSnapshot<Json> doc) {
    final d = data(doc);
    return Equipment(
      id: doc.id,
      name: d['name'] as String? ?? '',
      category: d['category'] as String? ?? '',
      code: d['code'] as String? ?? '',
      illustration: d['illustration'] as String? ?? 'camera',
      background: Color((d['background'] as num?)?.toInt() ?? 0xFFD9E3EF),
      room: d['room'] as String? ?? '',
      summary: d['summary'] as String? ?? '',
      kit: [for (final k in d['kit'] as List? ?? const []) k.toString()],
      photos: [for (final raw in d['photos'] as List? ?? const []) ?MediaFile.fromMap(raw)],
      responsible: d['responsible'] as String? ?? '',
      maxDays: (d['maxDays'] as num?)?.toInt() ?? 3,
      requiresApproval: d['requiresApproval'] as bool? ?? true,
      condition: d['condition'] as String? ?? 'Відмінний',
      state: byName(EquipmentState.values, d['state'], EquipmentState.available),
      serviceUntil: date(d['serviceUntil']),
    );
  }

  static Json equipmentToMap(Equipment e) => {
    'name': e.name,
    'category': e.category,
    'code': e.code,
    // для перевірки унікальності номера без урахування регістру
    'codeKey': e.code.toUpperCase(),
    'illustration': e.illustration,
    'background': e.background.toARGB32(),
    'room': e.room,
    'summary': e.summary,
    'kit': e.kit,
    'photos': [for (final p in e.photos) p.toMap()],
    'responsible': e.responsible,
    'maxDays': e.maxDays,
    'requiresApproval': e.requiresApproval,
    'condition': e.condition,
    'state': e.state.name,
    'serviceUntil': e.serviceUntil == null ? null : Timestamp.fromDate(e.serviceUntil!),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  // --- категорії ---

  static Category category(DocumentSnapshot<Json> doc) {
    final d = data(doc);
    return Category(
      id: doc.id,
      name: d['name'] as String? ?? '',
      icon: d['icon'] as String? ?? 'camera',
      order: (d['order'] as num?)?.toInt() ?? 0,
    );
  }

  static Json categoryToMap(Category c) => {'name': c.name, 'icon': c.icon, 'order': c.order};

  // --- бронювання ---

  static Booking booking(DocumentSnapshot<Json> doc) {
    final d = data(doc);
    return Booking(
      id: doc.id,
      equipmentId: d['equipmentId'] as String? ?? '',
      userId: d['userId'] as String? ?? '',
      userName: d['userName'] as String? ?? '',
      userGroup: d['userGroup'] as String? ?? '',
      start: date(d['start']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      end: date(d['end']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      purpose: d['purpose'] as String? ?? 'Навчання',
      note: d['note'] as String? ?? '',
      remind: d['remind'] as bool? ?? true,
      status: byName(BookingStatus.values, d['status'], BookingStatus.pending),
      rejectReason: d['rejectReason'] as String?,
      createdAt: date(d['createdAt']) ?? DateTime.now(),
      issuedAt: date(d['issuedAt']),
      returnedAt: date(d['returnedAt']),
    );
  }

  // те, що змінює власник; createdAt ставиться лише при створенні
  static Json bookingToMap(Booking b) => {
    'equipmentId': b.equipmentId,
    'userId': b.userId,
    'userName': b.userName,
    'userGroup': b.userGroup,
    'start': Timestamp.fromDate(b.start),
    'end': Timestamp.fromDate(b.end),
    'purpose': b.purpose,
    'note': b.note,
    'remind': b.remind,
    'status': b.status.name,
    'rejectReason': b.rejectReason,
    'issuedAt': b.issuedAt == null ? null : Timestamp.fromDate(b.issuedAt!),
    'returnedAt': b.returnedAt == null ? null : Timestamp.fromDate(b.returnedAt!),
  };

  // --- сповіщення ---

  static AppNotification notification(DocumentSnapshot<Json> doc) {
    final d = data(doc);
    return AppNotification(
      id: doc.id,
      userId: d['userId'] as String? ?? '',
      kind: byName(NotificationKind.values, d['kind'], NotificationKind.info),
      title: d['title'] as String? ?? '',
      body: d['body'] as String? ?? '',
      createdAt: date(d['createdAt']) ?? DateTime.now(),
      read: d['read'] as bool? ?? false,
      bookingId: d['bookingId'] as String?,
    );
  }

  static Json notificationToMap(AppNotification n) => {
    'userId': n.userId,
    'kind': n.kind.name,
    'title': n.title,
    'body': n.body,
    'bookingId': n.bookingId,
    'read': n.read,
    'createdAt': Timestamp.fromDate(n.createdAt),
  };

  // --- профіль ---

  static UserProfile profile(DocumentSnapshot<Json> doc) {
    if (!doc.exists) return const UserProfile();
    final d = data(doc);
    return UserProfile.fromMap(d, createdAt: date(d['createdAt']));
  }

  // помилки firestore людською мовою
  static DataFailure failure(FirebaseException e) => DataFailure(switch (e.code) {
    'permission-denied' => 'Недостатньо прав для цієї дії.',
    'unavailable' || 'deadline-exceeded' => 'Немає з’єднання з сервером. Спробуйте ще раз.',
    'not-found' => 'Запис уже видалено.',
    'aborted' => 'Дані щойно змінилися. Спробуйте ще раз.',
    _ => 'Помилка бази даних: ${e.message ?? e.code}',
  });

  // помилки потоку знімків (наприклад, відібрали права) теж стають DataFailure
  static Stream<T> watch<T>(Stream<T> source) => source.transform(
    StreamTransformer.fromHandlers(
      handleError: (error, stack, sink) => sink.addError(error is FirebaseException ? failure(error) : error, stack),
    ),
  );

  // виконує дію і перекладає помилки firestore у DataFailure
  static Future<T> guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException catch (e) {
      throw failure(e);
    }
  }
}
