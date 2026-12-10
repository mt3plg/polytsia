import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/repositories/auth_repository.dart';
import '../../../core/data/storage/preferences_store.dart';
import '../../../core/services/analytics_service.dart';

part 'login_event.dart';
part 'login_state.dart';

// вхід: UI шле LoginSubmitted, блок іде в репозиторій і повертає Loading → Success або Failure
class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc({required this._repository, required this._preferences, AnalyticsService? analytics})
    : _analytics = analytics ?? const AnalyticsService.disabled(),
      super(const LoginInitial()) {
    // droppable: подвійне натискання не створить два запити
    on<LoginSubmitted>(_onSubmitted, transformer: droppable());
    on<LoginErrorDismissed>((event, emit) {
      if (state is LoginFailure) emit(const LoginInitial());
    });
  }

  final AuthRepository _repository;
  final PreferencesStore _preferences;
  final AnalyticsService _analytics;

  // пошта з минулого входу, щоб не вводити її щоразу
  String? get rememberedEmail => _preferences.lastEmail;

  Future<void> _onSubmitted(LoginSubmitted event, Emitter<LoginState> emit) async {
    // друге натискання, поки йде запит, ігноруємо
    if (state is LoginLoading) return;
    emit(const LoginLoading());
    try {
      await _repository.signIn(email: event.email, password: event.password);
      await _preferences.setLastEmail(event.email);
      _analytics.login();
      emit(const LoginSuccess());
    } on AuthFailure catch (e) {
      emit(LoginFailure(e.message));
    } catch (_) {
      emit(const LoginFailure('Помилка авторизації. Спробуйте ще раз.'));
    }
  }
}
