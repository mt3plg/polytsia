import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/environment.dart';
import '../../app/routes.dart';
import '../../core/data/models/models.dart';
import '../../core/data/repositories/auth_repository.dart';
import '../../core/services/crash_reporter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/codes.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/menu_group.dart';
import '../../core/widgets/pass_card.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/user_avatar.dart';
import '../auth/bloc/auth_bloc.dart';
import '../bookings/bloc/bookings_bloc.dart';
import '../catalog/bloc/catalog_bloc.dart';
import '../notifications/bloc/notifications_bloc.dart';
import 'bloc/profile_bloc.dart';

// профіль: пропуск, статистика, меню. дані — з ProfileBloc (auth + локальний профіль) і BookingsBloc
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _verifying = false;

  Future<void> _verifyEmail(BuildContext context, AppUser user) async {
    // поки йде запит, повторне натискання нічого не робить
    if (_verifying) return;
    setState(() => _verifying = true);
    String title, text;
    try {
      final sent = await context.read<AuthRepository>().sendEmailVerification();
      title = sent ? 'Лист надіслано' : 'Пошту підтверджено';
      text = sent ? 'Перейдіть за посиланням у листі на ${user.email}.' : 'Дякуємо, вашу пошту вже підтверджено.';
    } on AuthFailure catch (e) {
      title = 'Не вдалося надіслати';
      text = e.message;
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
    if (context.mounted) await _alert(context, title, text);
  }

  Future<void> _testError(BuildContext context) async {
    await context.read<CrashReporter>().sendTestError();
    if (context.mounted) {
      await _alert(context, 'Помилку записано', 'Звіт з’явиться в Firebase Crashlytics протягом кількох хвилин.');
    }
  }

  // випадковий дотик не має вбивати застосунок
  Future<void> _confirmCrash(BuildContext context) async {
    final reporter = context.read<CrashReporter>();
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Аварійне завершення'),
        content: const Text('Застосунок закриється, звіт піде в Crashlytics після наступного запуску.'),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(ctx, false), child: const Text('Скасувати')),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Завершити'),
          ),
        ],
      ),
    );
    if (ok ?? false) reporter.crash();
  }

  static Future<void> _alert(BuildContext context, String title, String text) => showCupertinoDialog<void>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        CupertinoDialogAction(isDefaultAction: true, onPressed: () => Navigator.pop(ctx), child: const Text('Добре')),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    // перебудовується, коли змінили ім’я, фото, телефон чи групу
    final profile = context.watch<ProfileBloc>().state;
    final user = profile.user;
    if (user == null) return const SizedBox.shrink();
    final unread = context.select((NotificationsBloc b) => b.state.unread);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, AppSpacing.tabBarInset),
        children: [
          const LargeHeader(title: 'Профіль', overline: 'Обліковий запис'),
          const SizedBox(height: 16),
          // тап по пропуску = редагування, окремі кнопки не потрібні
          Semantics(
            button: true,
            label: 'Редагувати профіль',
            child: GestureDetector(
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.editProfile),
              child: _MemberPass(user: user, details: profile.details),
            ),
          ),
          const SizedBox(height: 16),
          const _Stats(),
          const SizedBox(height: 16),
          MenuGroup(
            children: [
              MenuRow(
                icon: 'bell',
                label: 'Сповіщення',
                badge: unread > 0 ? unread : null,
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.notifications),
              ),
              if (!user.emailVerified)
                MenuRow(
                  icon: 'mail-check',
                  label: 'Підтвердити пошту',
                  badge: 1,
                  loading: _verifying,
                  onTap: () => _verifyEmail(context, user),
                ),
              MenuRow(
                icon: 'log-out',
                label: 'Вийти',
                destructive: true,
                showChevron: false,
                // на екран входу перекине слухач у PolytsiaApp
                onTap: () => context.read<AuthBloc>().add(const AuthSignOutRequested()),
              ),
            ],
          ),
          // адміністрування бачить лише лаборант
          if (profile.isAdmin) ...[
            const SizedBox(height: 24),
            const Padding(padding: EdgeInsets.only(left: 2, bottom: 8), child: MonoLabel('Адміністрування')),
            Builder(
              builder: (context) {
                final total = context.select((CatalogBloc b) => b.state.equipment.length);
                final pending = context.select(
                  (BookingsBloc b) =>
                      b.state.all.where((x) => x.status == BookingStatus.pending && x.end.isAfter(b.state.now)).length,
                );
                return MenuGroup(
                  children: [
                    MenuRow(
                      icon: 'wrench',
                      label: 'Обладнання',
                      value: '$total',
                      onTap: () => Navigator.of(context).pushNamed(AppRoutes.adminEquipment),
                    ),
                    MenuRow(
                      icon: 'inbox',
                      label: 'Заявки',
                      badge: pending > 0 ? pending : null,
                      onTap: () => Navigator.of(context).pushNamed(AppRoutes.adminRequests),
                    ),
                  ],
                );
              },
            ),
          ],
          // лише в середовищі dev (flutter run --flavor dev), для перевірки crashlytics
          if (context.read<AppEnvironment>().developerTools) ...[
            const SizedBox(height: 24),
            const Padding(padding: EdgeInsets.only(left: 2, bottom: 8), child: MonoLabel('Для розробника')),
            MenuGroup(
              children: [
                MenuRow(icon: 'bug', label: 'Надіслати тестову помилку', onTap: () => _testError(context)),
                MenuRow(
                  icon: 'triangle-alert',
                  label: 'Аварійне завершення',
                  destructive: true,
                  showChevron: false,
                  onTap: () => _confirmCrash(context),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MemberPass extends StatelessWidget {
  const _MemberPass({required this.user, required this.details});

  final AppUser user;
  final UserProfile details;

  @override
  Widget build(BuildContext context) {
    final caption = [if (details.group.isNotEmpty) details.group, details.role.label.toLowerCase()].join(' · ');
    return PassCard(
      top: Row(
        children: [
          UserAvatar(initials: user.initials, photoUrl: user.photoUrl),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono(size: 13, color: AppColors.onInkMuted).copyWith(letterSpacing: 0),
                ),
              ],
            ),
          ),
          const AppIcon('chevron-right', size: 22, color: AppColors.onInkMuted),
        ],
      ),
      bottom: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MonoLabel('Ваш пропуск', color: AppColors.onInkMuted, size: 10),
                const SizedBox(height: 6),
                Text(
                  user.passId,
                  style: AppTextStyles.mono(
                    size: 17,
                    color: Colors.white,
                    weight: FontWeight.w600,
                  ).copyWith(letterSpacing: 0),
                ),
                Text(caption, style: AppTextStyles.mono(size: 11, color: AppColors.onInkMuted)),
              ],
            ),
          ),
          const Barcode(width: 120, height: 38, color: Colors.white),
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats();

  @override
  Widget build(BuildContext context) {
    // лічильники рахуються з моїх бронювань
    final s = context.watch<BookingsBloc>().state;
    final items = [
      (s.activeCount, 'Активне', AppColors.accent),
      (s.completedCount, 'Завершено', AppColors.ink),
      (s.overdueCount, 'Прострочено', s.overdueCount > 0 ? AppColors.bad : AppColors.ink),
    ];
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) Container(width: 1, height: 48, color: AppColors.line),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${items[i].$1}',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: items[i].$3),
                    ),
                    MonoLabel(items[i].$2, size: 10),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
