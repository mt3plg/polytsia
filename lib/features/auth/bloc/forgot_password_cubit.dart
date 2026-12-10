import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/repositories/auth_repository.dart';
import '../../../core/services/analytics_service.dart';

enum ForgotStatus { editing, loading, sent, failure }

class ForgotPasswordState extends Equatable {
  const ForgotPasswordState({this.status = ForgotStatus.editing, this.email = '', this.secondsLeft = 0, this.error});

  final ForgotStatus status;
  final String email;

  // скільки чекати до повторного листа
  final int secondsLeft;
  final String? error;

  bool get wasSent => status == ForgotStatus.sent || (status == ForgotStatus.loading && email.isNotEmpty);
  bool get canResend => secondsLeft == 0 && status != ForgotStatus.loading;

  // 60 → «1:00», 59 → «0:59»
  String get countdown => '${secondsLeft ~/ 60}:${(secondsLeft % 60).toString().padLeft(2, '0')}';

  @override
  List<Object?> get props => [status, email, secondsLeft, error];
}

// тут досить cubit: подій мало, а таймер зручно тримати поруч зі станом
class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  ForgotPasswordCubit({required this._repository, AnalyticsService? analytics, this.resendDelay = 60})
    : _analytics = analytics ?? const AnalyticsService.disabled(),
      super(const ForgotPasswordState());

  final AuthRepository _repository;
  final AnalyticsService _analytics;
  final int resendDelay;
  Timer? _timer;

  Future<void> send(String email) async {
    if (state.status == ForgotStatus.loading || state.secondsLeft > 0) return;
    emit(ForgotPasswordState(status: ForgotStatus.loading, email: state.email));
    try {
      await _repository.sendPasswordReset(email: email);
      _analytics.event('password_reset_requested');
      emit(ForgotPasswordState(status: ForgotStatus.sent, email: email.trim(), secondsLeft: resendDelay));
      _startTimer();
    } on AuthFailure catch (e) {
      emit(ForgotPasswordState(status: ForgotStatus.failure, email: state.email, error: e.message));
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      final left = state.secondsLeft - 1;
      if (left <= 0) t.cancel();
      emit(ForgotPasswordState(status: state.status, email: state.email, secondsLeft: left < 0 ? 0 : left));
    });
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
