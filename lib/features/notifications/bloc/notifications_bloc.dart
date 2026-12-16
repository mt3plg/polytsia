import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/models.dart';
import '../../../core/data/repositories/notification_repository.dart';
import '../../../core/data/repositories/data_failure.dart';
import '../../../core/data/repositories/profile_repository.dart';
import '../../../core/services/clock.dart';
import '../../../core/utils/dates.dart';

part 'notifications_event.dart';
part 'notifications_state.dart';

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc({required this._repository, required this._profiles, Clock clock = const Clock()})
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

  // налаштування сповіщень зберігаються в профілі (users/{uid}), як у специфікації лр2
  final ProfileRepository _profiles;
  final Clock _clock;

  AppUser? _user;
  UserProfile _profile = const UserProfile();

  Future<void> _onUserChanged(NotificationsUserChanged event, Emitter<NotificationsState> emit) async {
    final user = _user = event.user;
    _profile = const UserProfile();
    if (user == null) return emit(NotificationsState(now: _clock.now()));
    emit(NotificationsState(status: NotificationsStatus.loading, uid: user.uid, now: _clock.now()));
    await _repository.seedDemo(user);
    await Future.wait([
      emit.onEach<List<AppNotification>>(
        _repository.watchFor(user.uid),
        onData: (items) => emit(state.copyWith(status: NotificationsStatus.ready, items: items, now: _clock.now())),
        onError: (_, _) => emit(state.copyWith(status: NotificationsStatus.ready, now: _clock.now())),
      ),
      emit.onEach<UserProfile>(
        _profiles.watch(user.uid),
        onData: (profile) {
          _profile = profile;
          emit(state.copyWith(pushEnabled: profile.pushEnabled));
        },
        onError: (_, _) {},
      ),
    ]);
  }

  // перемикач одразу змінюється на екрані; якщо запис не вдався — повертається назад
  Future<void> _onPushToggled(NotificationsPushToggled event, Emitter<NotificationsState> emit) async {
    final user = _user;
    if (user == null) return;
    final before = state.pushEnabled;
    emit(state.copyWith(pushEnabled: event.enabled));
    try {
      await _profiles.save(
        user.uid,
        _profile.copyWith(
          pushEnabled: event.enabled,
          email: user.email,
          fullName: _profile.fullName.isEmpty ? user.name : null,
        ),
      );
    } on DataFailure {
      emit(state.copyWith(pushEnabled: before));
    }
  }
}
