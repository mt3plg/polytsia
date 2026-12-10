import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/models.dart';
import '../../../core/data/repositories/notification_repository.dart';
import '../../../core/data/storage/preferences_store.dart';
import '../../../core/services/clock.dart';
import '../../../core/utils/dates.dart';

part 'notifications_event.dart';
part 'notifications_state.dart';

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc({required this._repository, required this._preferences, Clock clock = const Clock()})
    : _clock = clock,
      super(NotificationsState(now: clock.now())) {
    on<NotificationsUserChanged>(_onUserChanged, transformer: restartable());
    on<NotificationOpened>((event, emit) => _repository.markRead(event.id));
    on<NotificationsAllReadRequested>((event, emit) async {
      final uid = state.uid;
      if (uid != null) await _repository.markAllRead(uid);
    });
    on<NotificationsPushToggled>(_onPushToggled);
  }

  final NotificationRepository _repository;
  final PreferencesStore _preferences;
  final Clock _clock;

  Future<void> _onUserChanged(NotificationsUserChanged event, Emitter<NotificationsState> emit) async {
    final user = event.user;
    if (user == null) return emit(NotificationsState(now: _clock.now()));
    emit(
      NotificationsState(
        status: NotificationsStatus.loading,
        uid: user.uid,
        pushEnabled: _preferences.pushEnabled(user.uid),
        now: _clock.now(),
      ),
    );
    await _repository.seedDemo(user);
    await emit.onEach<List<AppNotification>>(
      _repository.watchFor(user.uid),
      onData: (items) => emit(state.copyWith(status: NotificationsStatus.ready, items: items, now: _clock.now())),
    );
  }

  // перемикач push запам’ятовується на пристрої
  Future<void> _onPushToggled(NotificationsPushToggled event, Emitter<NotificationsState> emit) async {
    final uid = state.uid;
    if (uid == null) return;
    emit(state.copyWith(pushEnabled: event.enabled));
    await _preferences.setPushEnabled(uid, event.enabled);
  }
}
