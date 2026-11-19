import 'package:flutter/material.dart';

import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/profile/change_password_screen.dart';
import '../features/shell/main_shell.dart';

/// Іменовані маршрути застосунку. Шлях на кшталт /profile/change-password
/// Navigator розгортає в стек '/', '/profile', '/profile/change-password'.
abstract final class AppRoutes {
  static const login = '/';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const home = '/home';
  static const catalog = '/catalog';
  static const bookings = '/bookings';
  static const profile = '/profile';
  static const changePassword = '/profile/change-password';

  static Route<void>? onGenerateRoute(RouteSettings settings) {
    final Widget? page = switch (settings.name) {
      login => const LoginScreen(),
      register => const RegisterScreen(),
      forgotPassword => const ForgotPasswordScreen(),
      home => const MainShell(),
      catalog => const MainShell(initialTab: MainShell.catalogTab),
      bookings => const MainShell(initialTab: MainShell.bookingsTab),
      profile => const MainShell(initialTab: MainShell.profileTab),
      changePassword => const ChangePasswordScreen(),
      _ => null,
    };
    if (page == null) return null;
    return MaterialPageRoute<void>(builder: (_) => page, settings: settings);
  }
}
