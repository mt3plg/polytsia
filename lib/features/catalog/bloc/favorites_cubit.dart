import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/storage/preferences_store.dart';

class FavoritesState extends Equatable {
  const FavoritesState({this.uid, this.ids = const {}});

  final String? uid;
  final Set<String> ids;

  bool contains(String id) => ids.contains(id);

  @override
  List<Object?> get props => [uid, ids];
}

// обране зберігається на пристрої окремо для кожного акаунта
class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit(this._preferences) : super(const FavoritesState());

  final PreferencesStore _preferences;

  void userChanged(String? uid) =>
      emit(uid == null ? const FavoritesState() : FavoritesState(uid: uid, ids: _preferences.favorites(uid)));

  Future<void> toggle(String equipmentId) async {
    final uid = state.uid;
    if (uid == null) return;
    final ids = {...state.ids};
    if (!ids.remove(equipmentId)) ids.add(equipmentId);
    emit(FavoritesState(uid: uid, ids: ids));
    await _preferences.setFavorites(uid, ids);
  }
}
