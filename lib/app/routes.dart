import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/data/repositories/booking_repository.dart';
import '../core/data/repositories/equipment_repository.dart';
import '../core/data/repositories/notification_repository.dart';
import '../core/services/clock.dart';
import '../features/admin/admin_equipment_screen.dart';
import '../features/admin/bloc/requests_bloc.dart';
import '../features/admin/equipment_edit_screen.dart';
import '../features/admin/requests_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/bookings/booking_detail_screen.dart';
import '../features/catalog/equipment_detail_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/profile/change_password_screen.dart';
import '../features/profile/edit_profile_screen.dart';
import '../features/shell/main_shell.dart';

// всі маршрути тут. /profile/change-password навігатор сам розкладе в стек
abstract final class AppRoutes {
  static const login = '/';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const home = '/home';
  static const catalog = '/catalog';
  static const bookings = '/bookings';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const changePassword = '/profile/change-password';
  static const notifications = '/notifications';

  // аргумент — id речі
  static const equipment = '/equipment';

  // аргумент — id бронювання
  static const booking = '/booking';
  static const adminEquipment = '/admin/equipment';

  // аргумент — id речі або null для нової
  static const adminEquipmentEdit = '/admin/equipment/edit';
  static const adminRequests = '/admin/requests';

  static Route<void>? onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;
    final Widget? page = switch (settings.name) {
      login => const LoginScreen(),
      register => const RegisterScreen(),
      forgotPassword => ForgotPasswordScreen(initialEmail: args as String?),
      home => const MainShell(),
      catalog => const MainShell(initialTab: MainShell.catalogTab),
      bookings => const MainShell(initialTab: MainShell.bookingsTab),
      profile => const MainShell(initialTab: MainShell.profileTab),
      editProfile => const EditProfileScreen(),
      changePassword => const ChangePasswordScreen(),
      notifications => const NotificationsScreen(),
      equipment when args is String => EquipmentDetailScreen(equipmentId: args),
      booking when args is String => BookingDetailScreen(bookingId: args),
      adminEquipment => const AdminEquipmentScreen(),
      adminEquipmentEdit => EquipmentEditScreen(equipmentId: args as String?),
      // блок заявок потрібен лише цьому екрану, тож живе разом з маршрутом
      adminRequests => BlocProvider(
        create: (context) => RequestsBloc(
          bookingRepository: context.read<BookingRepository>(),
          equipmentRepository: context.read<EquipmentRepository>(),
          notificationRepository: context.read<NotificationRepository>(),
          clock: context.read<Clock>(),
        )..add(const RequestsSubscriptionRequested()),
        child: const RequestsScreen(),
      ),
      _ => null,
    };
    if (page == null) return null;
    // форма нової речі відкривається знизу, як модальний екран
    return MaterialPageRoute<void>(
      builder: (_) => page,
      settings: settings,
      fullscreenDialog: settings.name == adminEquipmentEdit,
    );
  }
}
