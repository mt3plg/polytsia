import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/models.dart';
import '../../../core/data/repositories/auth_repository.dart';
import '../../../core/data/repositories/profile_repository.dart';
import '../../../core/services/analytics_service.dart';

part 'register_event.dart';
part 'register_state.dart';

// реєстрація: акаунт у firebase auth, а телефон і роль — у локальний профіль
class RegisterBloc extends Bloc<RegisterEvent, RegisterState> {
  RegisterBloc({
    required AuthRepository authRepository,
    required ProfileRepository profileRepository,
    AnalyticsService? analytics,
  }) : _auth = authRepository,
       _profiles = profileRepository,
       _analytics = analytics ?? const AnalyticsService.disabled(),
       super(const RegisterState()) {
    on<RegisterRoleSelected>((event, emit) => emit(state.copyWith(role: event.role)));
    on<RegisterPhotoChanged>((event, emit) => emit(state.copyWith(photoUrl: () => event.photoUrl)));
    on<RegisterAgreementToggled>((event, emit) => emit(state.copyWith(agreed: !state.agreed)));
    // droppable: подвійне натискання не створить два запити
    on<RegisterSubmitted>(_onSubmitted, transformer: droppable());
  }

  final AuthRepository _auth;
  final ProfileRepository _profiles;
  final AnalyticsService _analytics;

  Future<void> _onSubmitted(RegisterSubmitted event, Emitter<RegisterState> emit) async {
    if (state.status == RegisterStatus.loading || !state.agreed) return;
    emit(state.copyWith(status: RegisterStatus.loading, error: () => null));
    try {
      await _auth.signUp(
        fullName: event.fullName,
        email: event.email,
        password: event.password,
        photoUrl: state.photoUrl,
      );
      final uid = _auth.currentUser?.uid;
      if (uid != null) {
        await _profiles.save(uid, UserProfile(phone: event.phone.trim(), role: state.role));
      }
      _analytics.signUp();
      emit(state.copyWith(status: RegisterStatus.success, email: event.email.trim()));
    } on AuthFailure catch (e) {
      emit(state.copyWith(status: RegisterStatus.failure, error: () => e.message));
    }
  }
}
