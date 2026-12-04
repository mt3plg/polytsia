import 'package:flutter/material.dart';

import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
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

  static Route<void>? onGenerateRoute(RouteSettings settings) {
    final Widget? page = switch (settings.name) {
      login => const LoginScreen(),
      register => const RegisterScreen(),
      forgotPassword => ForgotPasswordScreen(initialEmail: settings.arguments as String?),
      home => const MainShell(),
      catalog => const MainShell(initialTab: MainShell.catalogTab),
      bookings => const MainShell(initialTab: MainShell.bookingsTab),
      profile => const MainShell(initialTab: MainShell.profileTab),
      editProfile => const EditProfileScreen(),
      changePassword => const ChangePasswordScreen(),
      _ => null,
    };
    if (page == null) return null;
    return MaterialPageRoute<void>(builder: (_) => page, settings: settings);
  }
}
