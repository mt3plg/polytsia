part of 'notifications_bloc.dart';

enum NotificationsStatus { initial, loading, ready }

class NotificationsState extends Equatable {
  const NotificationsState({
    required this.now,
    this.status = NotificationsStatus.initial,
    this.uid,
    this.items = const [],
    this.pushEnabled = true,
  });

  final NotificationsStatus status;
  final String? uid;
  final List<AppNotification> items;
  final bool pushEnabled;
  final DateTime now;

  int get unread => items.where((n) => !n.read).length;

  List<AppNotification> get today => items.where((n) => Dates.sameDay(n.createdAt, now)).toList();

  List<AppNotification> get earlier => items.where((n) => !Dates.sameDay(n.createdAt, now)).toList();

  NotificationsState copyWith({
    NotificationsStatus? status,
    List<AppNotification>? items,
    bool? pushEnabled,
    DateTime? now,
  }) => NotificationsState(
    status: status ?? this.status,
    uid: uid,
    items: items ?? this.items,
    pushEnabled: pushEnabled ?? this.pushEnabled,
    now: now ?? this.now,
  );

  @override
  List<Object?> get props => [status, uid, items, pushEnabled, now];
}
