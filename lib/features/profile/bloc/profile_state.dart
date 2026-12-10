part of 'profile_bloc.dart';

enum ProfileStatus { initial, loading, ready, saving, saved, failure }

class ProfileState extends Equatable {
  const ProfileState({this.status = ProfileStatus.initial, this.user, this.details = const UserProfile(), this.error});

  final ProfileStatus status;
  final AppUser? user;
  final UserProfile details;
  final String? error;

  bool get isAdmin => details.isAdmin;

  ProfileState copyWith({ProfileStatus? status, AppUser? user, UserProfile? details, String? Function()? error}) =>
      ProfileState(
        status: status ?? this.status,
        user: user ?? this.user,
        details: details ?? this.details,
        error: error != null ? error() : this.error,
      );

  @override
  List<Object?> get props => [status, user, details, error];
}
