import 'package:equatable/equatable.dart';

enum NotificationKind { reminder, confirmed, rejected, service, info }

class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.read = false,
    this.bookingId,
  });

  final String id;
  final String userId;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;

  // куди веде натискання
  final String? bookingId;

  AppNotification markRead() => AppNotification(
    id: id,
    userId: userId,
    kind: kind,
    title: title,
    body: body,
    createdAt: createdAt,
    read: true,
    bookingId: bookingId,
  );

  @override
  List<Object?> get props => [id, userId, kind, title, body, createdAt, read, bookingId];
}
