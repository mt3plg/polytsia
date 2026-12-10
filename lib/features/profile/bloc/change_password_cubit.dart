import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/repositories/auth_repository.dart';
import '../../../core/services/analytics_service.dart';

enum ChangePasswordStatus { editing, loading, success, needsRelogin, failure }

class ChangePasswordState extends Equatable {
  const ChangePasswordState({this.status = ChangePasswordStatus.editing, this.error});

  final ChangePasswordStatus status;
  final String? error;

  @override
  List<Object?> get props => [status, error];
}

class ChangePasswordCubit extends Cubit<ChangePasswordState> {
  ChangePasswordCubit({required this._repository, AnalyticsService? analytics})
    : _analytics = analytics ?? const AnalyticsService.disabled(),
      super(const ChangePasswordState());

  final AuthRepository _repository;
  final AnalyticsService _analytics;

  Future<void> submit({required String current, required String next}) async {
    if (state.status == ChangePasswordStatus.loading) return;
    emit(const ChangePasswordState(status: ChangePasswordStatus.loading));
    try {
      await _repository.changePassword(currentPassword: current, newPassword: next);
      _analytics.event('password_changed');
      emit(const ChangePasswordState(status: ChangePasswordStatus.success));
    } on AuthFailure catch (e) {
      if (e.needsRelogin) {
        emit(ChangePasswordState(status: ChangePasswordStatus.needsRelogin, error: e.message));
        return;
      }
      final wrongCurrent = e.code == 'invalid-credential' || e.code == 'wrong-password';
      emit(
        ChangePasswordState(
          status: ChangePasswordStatus.failure,
          error: wrongCurrent ? 'Поточний пароль неправильний.' : e.message,
        ),
      );
    }
  }

  // сеанс застарів — виходимо, слухач у корені поверне на вхід
  Future<void> signOut() => _repository.signOut();
}
