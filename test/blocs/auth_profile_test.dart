import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:polytsia/core/data/models/models.dart';
import 'package:polytsia/core/data/repositories/data_failure.dart';
import 'package:polytsia/core/data/repositories/media_repository.dart';
import 'package:polytsia/core/data/repositories/profile_repository.dart';
import 'package:polytsia/core/data/storage/preferences_store.dart';
import 'package:polytsia/features/auth/bloc/auth_bloc.dart';
import 'package:polytsia/features/auth/bloc/forgot_password_cubit.dart';
import 'package:polytsia/features/auth/bloc/login_bloc.dart';
import 'package:polytsia/features/auth/bloc/register_bloc.dart';
import 'package:polytsia/features/profile/bloc/change_password_cubit.dart';
import 'package:polytsia/features/profile/bloc/profile_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fake_auth_repository.dart';

const _email = 'o.kovalenko@lpnu.ua';
const _oldPhoto = MediaFile(
  path: 'users/uid-p/1.jpg',
  url: 'https://example.com/1.jpg',
  thumbPath: 'users/uid-p/1_thumb.jpg',
  thumbUrl: 'https://example.com/1_thumb.jpg',
  size: 100,
);
const _password = 'Polytsia1';

void main() {
  late FakeAuthRepository auth;
  late SharedPreferences prefs;
  late PreferencesStore store;
  late LocalProfileRepository profiles;
  late InMemoryMediaRepository media;

  setUp(() async {
    media = InMemoryMediaRepository();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    store = PreferencesStore(prefs);
    profiles = LocalProfileRepository(prefs);
    auth = FakeAuthRepository();
  });

  group('AuthBloc', () {
    blocTest<AuthBloc, AuthState>(
      'стежить за входом і виходом',
      build: () => AuthBloc(auth),
      act: (bloc) async {
        bloc.add(const AuthSubscriptionRequested());
        await pumpEventQueue();
        await auth.signIn(email: _email, password: _password);
        await pumpEventQueue();
        bloc.add(const AuthSignOutRequested());
      },
      expect: () => [
        isA<AuthState>().having((s) => s.isSignedIn, 'signed in', isTrue),
        isA<AuthState>().having((s) => s.isSignedIn, 'signed in', isFalse),
      ],
    );

    test('стартовий стан бере збереженого користувача', () {
      const user = AppUser(uid: 'u', email: 'u@example.com');
      expect(AuthBloc(FakeAuthRepository(signedIn: user)).state.user, user);
      expect(AuthBloc(auth).state.isSignedIn, isFalse);
    });
  });

  group('LoginBloc', () {
    blocTest<LoginBloc, LoginState>(
      'успішний вхід: loading → success, пошта запам’ятовується',
      build: () => LoginBloc(repository: auth, preferences: store),
      act: (bloc) => bloc.add(const LoginSubmitted(email: _email, password: _password)),
      expect: () => [const LoginLoading(), const LoginSuccess()],
      verify: (bloc) {
        expect(store.lastEmail, _email);
        expect(bloc.rememberedEmail, _email);
        expect(auth.currentUser?.email, _email);
      },
    );

    blocTest<LoginBloc, LoginState>(
      'неправильний пароль: loading → failure з текстом, потім можна закрити помилку',
      build: () => LoginBloc(repository: auth, preferences: store),
      act: (bloc) async {
        bloc.add(const LoginSubmitted(email: _email, password: 'wrong'));
        await pumpEventQueue();
        bloc.add(const LoginErrorDismissed());
      },
      expect: () => [const LoginLoading(), const LoginFailure('Неправильна пошта або пароль.'), const LoginInitial()],
      verify: (_) => expect(store.lastEmail, isNull),
    );

    blocTest<LoginBloc, LoginState>(
      'подвійне натискання — один запит (droppable)',
      build: () => LoginBloc(repository: auth, preferences: store),
      act: (bloc) => bloc
        ..add(const LoginSubmitted(email: _email, password: _password))
        ..add(const LoginSubmitted(email: _email, password: _password)),
      expect: () => [const LoginLoading(), const LoginSuccess()],
    );
  });

  group('RegisterBloc', () {
    blocTest<RegisterBloc, RegisterState>(
      'ПІБ, пошта, роль і телефон потрапляють у профіль users/{uid}',
      build: () => RegisterBloc(authRepository: auth, profileRepository: profiles, mediaRepository: media),
      act: (bloc) => bloc
        ..add(const RegisterRoleSelected(UserRole.labAssistant))
        ..add(
          const RegisterSubmitted(
            fullName: 'Ірина Петренко',
            email: 'i.petrenko@example.com',
            phone: ' +380671112233 ',
            password: 'Polytsia1',
          ),
        ),
      expect: () => [
        const RegisterState(role: UserRole.labAssistant),
        const RegisterState(role: UserRole.labAssistant, status: RegisterStatus.loading),
        const RegisterState(
          role: UserRole.labAssistant,
          status: RegisterStatus.success,
          email: 'i.petrenko@example.com',
        ),
      ],
      verify: (_) async {
        final saved = await profiles.load(auth.currentUser!.uid);
        expect(
          saved,
          const UserProfile(
            fullName: 'Ірина Петренко',
            email: 'i.petrenko@example.com',
            phone: '+380671112233',
            role: UserRole.labAssistant,
          ),
        );
        expect(media.uploaded, isEmpty);
      },
    );

    blocTest<RegisterBloc, RegisterState>(
      'фото з пристрою завантажується у users/{uid} після створення акаунта',
      build: () => RegisterBloc(authRepository: auth, profileRepository: profiles, mediaRepository: media),
      act: (bloc) => bloc
        ..add(const RegisterPhotoChanged('/tmp/me.jpg'))
        ..add(
          const RegisterSubmitted(
            fullName: 'Ірина Петренко',
            email: 'i.p@example.com',
            phone: '',
            password: 'Polytsia1',
          ),
        ),
      skip: 2,
      expect: () => [isA<RegisterState>().having((s) => s.status, 'status', RegisterStatus.success)],
      verify: (_) async {
        final uid = auth.currentUser!.uid;
        expect(media.uploaded.single.path, startsWith('users/$uid/'));
        expect((await profiles.load(uid)).photo, media.uploaded.single);
        expect(auth.currentUser!.photoUrl, media.uploaded.single.url);
      },
    );

    blocTest<RegisterBloc, RegisterState>(
      'фото не завантажилось — акаунт усе одно створено, з попередженням',
      build: () {
        media.failWith = const DataFailure('Немає з’єднання з сервером.');
        return RegisterBloc(authRepository: auth, profileRepository: profiles, mediaRepository: media);
      },
      act: (bloc) => bloc
        ..add(const RegisterPhotoChanged('/tmp/me.jpg'))
        ..add(
          const RegisterSubmitted(
            fullName: 'Ірина Петренко',
            email: 'i.p@example.com',
            phone: '',
            password: 'Polytsia1',
          ),
        ),
      skip: 2,
      expect: () => [
        isA<RegisterState>()
            .having((s) => s.status, 'status', RegisterStatus.success)
            .having((s) => s.warning, 'warning', contains('фото')),
      ],
    );

    blocTest<RegisterBloc, RegisterState>(
      'зайнята пошта → failure',
      build: () => RegisterBloc(authRepository: auth, profileRepository: profiles, mediaRepository: media),
      act: (bloc) =>
          bloc.add(const RegisterSubmitted(fullName: 'Хтось Інший', email: _email, phone: '', password: 'Polytsia1')),
      expect: () => [
        const RegisterState(status: RegisterStatus.loading),
        const RegisterState(status: RegisterStatus.failure, error: 'Акаунт з такою поштою вже існує.'),
      ],
    );

    blocTest<RegisterBloc, RegisterState>(
      'без згоди з правилами запит не йде',
      build: () => RegisterBloc(authRepository: auth, profileRepository: profiles, mediaRepository: media),
      act: (bloc) => bloc
        ..add(const RegisterAgreementToggled())
        ..add(const RegisterSubmitted(fullName: 'А Б', email: 'a@example.com', phone: '', password: 'Polytsia1')),
      expect: () => [const RegisterState(agreed: false)],
    );

    blocTest<RegisterBloc, RegisterState>(
      'фото можна обрати і прибрати',
      build: () => RegisterBloc(authRepository: auth, profileRepository: profiles, mediaRepository: media),
      act: (bloc) => bloc
        ..add(const RegisterPhotoChanged('/tmp/a.jpg'))
        ..add(const RegisterPhotoChanged(null)),
      expect: () => [const RegisterState(photoPath: '/tmp/a.jpg'), const RegisterState()],
    );
  });

  group('ForgotPasswordCubit', () {
    blocTest<ForgotPasswordCubit, ForgotPasswordState>(
      'після надсилання — відлік до повторного листа',
      build: () => ForgotPasswordCubit(repository: auth, resendDelay: 2),
      act: (cubit) async {
        await cubit.send(_email);
        await Future<void>.delayed(const Duration(milliseconds: 2200));
      },
      wait: const Duration(milliseconds: 10),
      expect: () => [
        const ForgotPasswordState(status: ForgotStatus.loading),
        const ForgotPasswordState(status: ForgotStatus.sent, email: _email, secondsLeft: 2),
        const ForgotPasswordState(status: ForgotStatus.sent, email: _email, secondsLeft: 1),
        const ForgotPasswordState(status: ForgotStatus.sent, email: _email),
      ],
      verify: (cubit) {
        expect(cubit.state.canResend, isTrue);
        expect(cubit.state.wasSent, isTrue);
      },
    );

    test('поки йде відлік, повторно не надсилає; формат 1:00', () async {
      final cubit = ForgotPasswordCubit(repository: auth);
      await cubit.send(_email);
      expect(cubit.state.countdown, '1:00');
      expect(cubit.state.canResend, isFalse);
      await cubit.send(_email);
      expect(cubit.state.secondsLeft, 60);
      await cubit.close();
    });
  });

  group('ChangePasswordCubit', () {
    setUp(() => auth.signIn(email: _email, password: _password));

    blocTest<ChangePasswordCubit, ChangePasswordState>(
      'правильний поточний пароль → success, новий пароль працює',
      build: () => ChangePasswordCubit(repository: auth),
      act: (cubit) => cubit.submit(current: _password, next: 'Polytsia2!'),
      expect: () => [
        const ChangePasswordState(status: ChangePasswordStatus.loading),
        const ChangePasswordState(status: ChangePasswordStatus.success),
      ],
      verify: (_) async {
        await auth.signOut();
        await auth.signIn(email: _email, password: 'Polytsia2!');
      },
    );

    blocTest<ChangePasswordCubit, ChangePasswordState>(
      'неправильний поточний пароль → зрозуміле повідомлення',
      build: () => ChangePasswordCubit(repository: auth),
      act: (cubit) => cubit.submit(current: 'wrong', next: 'Polytsia2!'),
      expect: () => [
        const ChangePasswordState(status: ChangePasswordStatus.loading),
        const ChangePasswordState(status: ChangePasswordStatus.failure, error: 'Поточний пароль неправильний.'),
      ],
    );
  });

  group('ProfileBloc', () {
    const user = AppUser(uid: 'uid-p', email: 'p@example.com', displayName: 'Петро Іваненко');

    setUp(() => auth = FakeAuthRepository(signedIn: user));

    blocTest<ProfileBloc, ProfileState>(
      'завантажує локальний профіль користувача',
      setUp: () => profiles.save(user.uid, const UserProfile(group: 'ПЗ-33', role: UserRole.teacher)),
      build: () => ProfileBloc(authRepository: auth, profileRepository: profiles, mediaRepository: media),
      act: (bloc) => bloc.add(const ProfileUserChanged(user)),
      expect: () => [
        const ProfileState(status: ProfileStatus.loading, user: user),
        const ProfileState(
          status: ProfileStatus.ready,
          user: user,
          details: UserProfile(group: 'ПЗ-33', role: UserRole.teacher),
        ),
      ],
    );

    blocTest<ProfileBloc, ProfileState>(
      'збереження: ім’я йде в auth, телефон і група — у профіль, роль не змінюється',
      setUp: () => profiles.save(user.uid, const UserProfile(role: UserRole.labAssistant)),
      build: () => ProfileBloc(authRepository: auth, profileRepository: profiles, mediaRepository: media),
      act: (bloc) async {
        bloc.add(const ProfileUserChanged(user));
        await pumpEventQueue();
        bloc.add(const ProfileSaveRequested(fullName: 'Петро Нечуй', phone: ' +380501234567 ', group: ' ПЗ-31 '));
      },
      skip: 2,
      expect: () => [
        isA<ProfileState>().having((s) => s.status, 'status', ProfileStatus.saving),
        // auth повідомив нове ім’я
        isA<ProfileState>().having((s) => s.user?.displayName, 'name', 'Петро Нечуй'),
        isA<ProfileState>()
            .having((s) => s.status, 'status', ProfileStatus.saved)
            .having((s) => s.details.group, 'group', 'ПЗ-31'),
        isA<ProfileState>().having((s) => s.status, 'status', ProfileStatus.ready),
      ],
      verify: (bloc) async {
        expect(
          await profiles.load(user.uid),
          const UserProfile(
            fullName: 'Петро Нечуй',
            email: 'p@example.com',
            phone: '+380501234567',
            group: 'ПЗ-31',
            role: UserRole.labAssistant,
          ),
        );
        expect(bloc.state.isAdmin, isTrue);
      },
    );

    blocTest<ProfileBloc, ProfileState>(
      'нове фото: завантаження у users/{uid}, посилання в auth і профілі, старе фото видаляється',
      setUp: () => profiles.save(user.uid, const UserProfile(photo: _oldPhoto)),
      build: () => ProfileBloc(authRepository: auth, profileRepository: profiles, mediaRepository: media),
      act: (bloc) async {
        bloc.add(const ProfileUserChanged(user));
        await pumpEventQueue();
        bloc.add(
          const ProfileSaveRequested(fullName: 'Петро Іваненко', phone: '', group: '', newPhotoPath: '/tmp/new.jpg'),
        );
        await pumpEventQueue();
      },
      verify: (bloc) async {
        final uploaded = media.uploaded.single;
        expect(uploaded.path, startsWith('users/${user.uid}/'));
        expect((await profiles.load(user.uid)).photo, uploaded);
        expect(auth.currentUser!.photoUrl, uploaded.url);
        expect(media.deleted, [_oldPhoto]);
      },
    );

    blocTest<ProfileBloc, ProfileState>(
      'прибрати фото',
      setUp: () => profiles.save(user.uid, const UserProfile(photo: _oldPhoto)),
      build: () => ProfileBloc(authRepository: auth, profileRepository: profiles, mediaRepository: media),
      act: (bloc) async {
        bloc.add(const ProfileUserChanged(user));
        await pumpEventQueue();
        bloc.add(const ProfileSaveRequested(fullName: 'Петро Іваненко', phone: '', group: '', removePhoto: true));
        await pumpEventQueue();
      },
      verify: (bloc) async {
        expect((await profiles.load(user.uid)).photo, isNull);
        expect(auth.currentUser!.photoUrl, isNull);
        expect(media.deleted, [_oldPhoto]);
      },
    );

    blocTest<ProfileBloc, ProfileState>(
      'сховище недоступне — профіль не змінюється, показуємо помилку',
      build: () {
        media.failWith = const DataFailure('Немає з’єднання з сервером.');
        return ProfileBloc(authRepository: auth, profileRepository: profiles, mediaRepository: media);
      },
      act: (bloc) async {
        bloc.add(const ProfileUserChanged(user));
        await pumpEventQueue();
        bloc.add(const ProfileSaveRequested(fullName: 'Інше Ім’я', phone: '', group: '', newPhotoPath: '/tmp/x.jpg'));
      },
      skip: 3,
      expect: () => [
        isA<ProfileState>()
            .having((s) => s.status, 'status', ProfileStatus.failure)
            .having((s) => s.error, 'error', 'Немає з’єднання з сервером.'),
      ],
      verify: (_) => expect(auth.currentUser!.displayName, 'Петро Іваненко'),
    );

    blocTest<ProfileBloc, ProfileState>(
      'вихід очищає стан',
      build: () => ProfileBloc(authRepository: auth, profileRepository: profiles, mediaRepository: media),
      act: (bloc) async {
        bloc.add(const ProfileUserChanged(user));
        await pumpEventQueue();
        bloc.add(const ProfileUserChanged(null));
      },
      skip: 2,
      expect: () => [const ProfileState()],
    );
  });
}
