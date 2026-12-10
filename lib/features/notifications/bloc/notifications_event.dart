part of 'notifications_bloc.dart';

sealed class NotificationsEvent {
  const NotificationsEvent();
}

final class NotificationsUserChanged extends NotificationsEvent {
  const NotificationsUserChanged(this.user);

  final AppUser? user;
}

final class NotificationOpened extends NotificationsEvent {
  const NotificationOpened(this.id);

  final String id;
}

final class NotificationsAllReadRequested extends NotificationsEvent {
  const NotificationsAllReadRequested();
}

final class NotificationsPushToggled extends NotificationsEvent {
  const NotificationsPushToggled(this.enabled);

  final bool enabled;
}
