import '../models/models.dart';
import 'live_list.dart';

abstract interface class NotificationRepository {
  Stream<List<AppNotification>> watchFor(String uid);

  Future<void> add(AppNotification notification);

  Future<void> markRead(String id);

  Future<void> markAllRead(String uid);

  Future<void> seedDemo(AppUser user);
}

class InMemoryNotificationRepository implements NotificationRepository {
  InMemoryNotificationRepository({this.demoFor});

  final _list = LiveList<AppNotification>();
  final List<AppNotification> Function(AppUser user)? demoFor;
  final _seeded = <String>{};

  @override
  Stream<List<AppNotification>> watchFor(String uid) => _list.watch().map(
    (all) => all.where((n) => n.userId == uid).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
  );

  @override
  Future<void> add(AppNotification notification) async => _list.mutate((items) => items.add(notification));

  @override
  Future<void> markRead(String id) async => _list.mutate((items) {
    final i = items.indexWhere((n) => n.id == id);
    if (i >= 0) items[i] = items[i].markRead();
  });

  @override
  Future<void> markAllRead(String uid) async => _list.mutate((items) {
    for (var i = 0; i < items.length; i++) {
      if (items[i].userId == uid && !items[i].read) items[i] = items[i].markRead();
    }
  });

  @override
  Future<void> seedDemo(AppUser user) async {
    if (demoFor == null || !_seeded.add(user.uid)) return;
    if (_list.items.any((n) => n.userId == user.uid)) return;
    final demo = demoFor!(user);
    _list.mutate((items) => items.addAll(demo));
  }
}
