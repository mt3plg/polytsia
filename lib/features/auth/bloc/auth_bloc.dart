import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/models.dart';
import '../../../core/data/repositories/auth_repository.dart';

part 'auth_event.dart';
part 'auth_state.dart';

// сеанс: хто зараз увійшов. на нього дивляться маршрутизація, вітання і всі «мої» дані
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository) : super(AuthState.fromUser(_repository.currentUser)) {
    on<AuthSubscriptionRequested>(_onSubscriptionRequested);
    on<AuthSignOutRequested>((event, emit) => _repository.signOut());
  }

  final AuthRepository _repository;

  // emit.onEach живе, поки живе блок: кожна зміна акаунта (вхід, вихід, нове ім’я) стає новим станом
  Future<void> _onSubscriptionRequested(AuthSubscriptionRequested event, Emitter<AuthState> emit) =>
      emit.onEach(_repository.userChanges(), onData: (user) => emit(AuthState.fromUser(user)));
}
