import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/models.dart';
import '../../../core/data/repositories/auth_repository.dart';
import '../../../core/data/repositories/data_failure.dart';
import '../../../core/data/repositories/media_repository.dart';
import '../../../core/data/repositories/profile_repository.dart';
import '../../../core/services/analytics_service.dart';

part 'register_event.dart';
part 'register_state.dart';

// реєстрація (фв-1): акаунт у firebase auth, профіль у users/{uid}, фото — у firebase storage
class RegisterBloc extends Bloc<RegisterEvent, RegisterState> {
  RegisterBloc({
    required AuthRepository authRepository,
    required ProfileRepository profileRepository,
    required MediaRepository mediaRepository,
    AnalyticsService? analytics,
  }) : _auth = authRepository,
       _profiles = profileRepository,
       _media = mediaRepository,
       _analytics = analytics ?? const AnalyticsService.disabled(),
       super(const RegisterState()) {
    on<RegisterRoleSelected>((event, emit) => emit(state.copyWith(role: event.role)));
    on<RegisterPhotoChanged>((event, emit) => emit(state.copyWith(photoPath: () => event.photoPath)));
    on<RegisterAgreementToggled>((event, emit) => emit(state.copyWith(agreed: !state.agreed)));
    // droppable: подвійне натискання не створить два запити
    on<RegisterSubmitted>(_onSubmitted, transformer: droppable());
  }

  final AuthRepository _auth;
  final ProfileRepository _profiles;
  final MediaRepository _media;
  final AnalyticsService _analytics;

  Future<void> _onSubmitted(RegisterSubmitted event, Emitter<RegisterState> emit) async {
    if (state.status == RegisterStatus.loading || !state.agreed) return;
    emit(state.copyWith(status: RegisterStatus.loading, error: () => null));
    try {
      await _auth.signUp(fullName: event.fullName, email: event.email, password: event.password);
      final account = _auth.currentUser;
      String? warning;
      if (account != null) {
        // фото можна завантажити лише тепер: правила сховища пускають у users/{uid} тільки власника
        MediaFile? photo;
        if (state.photoPath case final path?) {
          try {
            photo = await _media.uploadPhoto(path, folder: 'users/${account.uid}');
            await _auth.updateProfile(fullName: event.fullName, photoUrl: photo.url);
          } on DataFailure {
            photo = null;
            warning = 'Акаунт створено, але фото не завантажилось. Додайте його в профілі.';
          }
        }
        try {
          await _profiles.save(
            account.uid,
            UserProfile(
              fullName: event.fullName.trim(),
              email: account.email,
              phone: event.phone.trim(),
              role: state.role,
              photo: photo,
            ),
          );
        } on DataFailure catch (e) {
          warning = 'Акаунт створено, але профіль не збережено: ${e.message}';
        }
      }
      _analytics.signUp();
      emit(state.copyWith(status: RegisterStatus.success, email: event.email.trim(), warning: warning));
    } on AuthFailure catch (e) {
      emit(state.copyWith(status: RegisterStatus.failure, error: () => e.message));
    }
  }
}
