import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/models.dart';
import '../../../core/data/repositories/auth_repository.dart';
import '../../../core/data/repositories/data_failure.dart';
import '../../../core/data/repositories/media_repository.dart';
import '../../../core/data/repositories/profile_repository.dart';
import '../../../core/services/analytics_service.dart';

part 'profile_event.dart';
part 'profile_state.dart';

// профіль = акаунт з firebase auth (ім’я, фото, пошта) + документ users/{uid} у firestore
// (телефон, група, роль, фото, налаштування сповіщень). фото профілю лежить у firebase storage
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc({
    required AuthRepository authRepository,
    required ProfileRepository profileRepository,
    required MediaRepository mediaRepository,
    AnalyticsService? analytics,
  }) : _auth = authRepository,
       _profiles = profileRepository,
       _media = mediaRepository,
       _analytics = analytics ?? const AnalyticsService.disabled(),
       super(const ProfileState()) {
    // restartable: новий акаунт скасовує підписку попереднього, вихід — будь-яку
    on<ProfileUserChanged>(_onUserChanged, transformer: restartable());
    // droppable: повторне «Зберегти», поки триває запит, відкидається
    on<ProfileSaveRequested>(_onSaveRequested, transformer: droppable());
  }

  final AuthRepository _auth;
  final ProfileRepository _profiles;
  final MediaRepository _media;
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
        // без мережі чи без прав показуємо те, що вже є, і пояснюємо чому
        onError: (error, _) => emit(
          state.copyWith(
            status: ProfileStatus.ready,
            error: () => error is DataFailure ? error.message : 'Не вдалося завантажити профіль.',
          ),
        ),
      ),
    ]);
  }

  Future<void> _onSaveRequested(ProfileSaveRequested event, Emitter<ProfileState> emit) async {
    final user = state.user;
    if (user == null) return;
    emit(state.copyWith(status: ProfileStatus.saving, error: () => null));
    final old = state.details.photo;
    MediaFile? uploaded;
    try {
      // спершу файл у сховище, потім посилання на нього в профіль
      if (event.newPhotoPath case final path?) {
        uploaded = await _media.uploadPhoto(path, folder: 'users/${user.uid}');
      }
      final photo = uploaded ?? (event.removePhoto ? null : old);
      final photoUrl = uploaded?.url ?? (event.removePhoto ? null : user.photoUrl);
      await _auth.updateProfile(fullName: event.fullName, photoUrl: photoUrl);
      final details = state.details.copyWith(
        fullName: event.fullName.trim(),
        email: user.email,
        phone: event.phone.trim(),
        group: event.group.trim(),
        photo: () => photo,
      );
      await _profiles.save(user.uid, details);
      // старе фото вже ніде не використовується
      if (old != null && old != photo) await _deleteQuietly(old);
      _analytics.event('profile_updated', {'photo_changed': '${uploaded != null || event.removePhoto}'});
      // нові дані видно одразу, не чекаючи, поки їх повторить підписка
      emit(state.copyWith(status: ProfileStatus.saved, details: details));
      // «збережено» — разова подія для слухача, далі звичайний стан
      emit(state.copyWith(status: ProfileStatus.ready));
    } on AuthFailure catch (e) {
      await _rollback(uploaded);
      emit(state.copyWith(status: ProfileStatus.failure, error: () => e.message));
    } on DataFailure catch (e) {
      await _rollback(uploaded);
      emit(state.copyWith(status: ProfileStatus.failure, error: () => e.message));
    }
  }

  // профіль не зберігся — щойно завантажене фото нікому не потрібне
  Future<void> _rollback(MediaFile? uploaded) async {
    if (uploaded != null) await _deleteQuietly(uploaded);
  }

  Future<void> _deleteQuietly(MediaFile file) async {
    try {
      await _media.delete(file);
    } on DataFailure {
      // зайвий файл у сховищі не заважає роботі профілю
    }
  }
}
