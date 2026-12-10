import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/models.dart';
import '../../../core/data/repositories/auth_repository.dart';
import '../../../core/data/repositories/profile_repository.dart';
import '../../../core/services/analytics_service.dart';

part 'profile_event.dart';
part 'profile_state.dart';

// профіль = акаунт з firebase auth (ім’я, фото, пошта) + локальні дані (телефон, група, роль)
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc({
    required AuthRepository authRepository,
    required ProfileRepository profileRepository,
    AnalyticsService? analytics,
  }) : _auth = authRepository,
       _profiles = profileRepository,
       _analytics = analytics ?? const AnalyticsService.disabled(),
       super(const ProfileState()) {
    // restartable: новий акаунт скасовує підписку попереднього, вихід — будь-яку
    on<ProfileUserChanged>(_onUserChanged, transformer: restartable());
    // droppable: повторне «Зберегти», поки триває запит, відкидається
    on<ProfileSaveRequested>(_onSaveRequested, transformer: droppable());
  }

  final AuthRepository _auth;
  final ProfileRepository _profiles;
  final AnalyticsService _analytics;

  Future<void> _onUserChanged(ProfileUserChanged event, Emitter<ProfileState> emit) async {
    final user = event.user;
    if (user == null) return emit(const ProfileState());
    final uid = user.uid;
    emit(ProfileState(status: ProfileStatus.loading, user: user));
    // слухаємо обидва джерела одночасно, стан збирається з останніх значень кожного
    await Future.wait([
      emit.onEach<AppUser?>(
        _auth.userChanges().where((u) => u?.uid == uid),
        onData: (user) => emit(state.copyWith(user: user)),
      ),
      emit.onEach<UserProfile>(
        _profiles.watch(uid),
        onData: (details) => emit(state.copyWith(status: ProfileStatus.ready, details: details)),
      ),
    ]);
  }

  Future<void> _onSaveRequested(ProfileSaveRequested event, Emitter<ProfileState> emit) async {
    final user = state.user;
    if (user == null) return;
    emit(state.copyWith(status: ProfileStatus.saving, error: () => null));
    try {
      await _auth.updateProfile(fullName: event.fullName, photoUrl: event.photoUrl);
      final details = state.details.copyWith(phone: event.phone.trim(), group: event.group.trim());
      await _profiles.save(user.uid, details);
      _analytics.event('profile_updated', {'photo_changed': '${event.photoUrl != user.photoUrl}'});
      // нові дані видно одразу, не чекаючи, поки їх повторить підписка
      emit(state.copyWith(status: ProfileStatus.saved, details: details));
      // «збережено» — разова подія для слухача, далі звичайний стан
      emit(state.copyWith(status: ProfileStatus.ready));
    } on AuthFailure catch (e) {
      emit(state.copyWith(status: ProfileStatus.failure, error: () => e.message));
    }
  }
}
