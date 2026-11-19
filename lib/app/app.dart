import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'routes.dart';

class PolytsiaApp extends StatelessWidget {
  const PolytsiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Полиця',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      initialRoute: AppRoutes.login,
      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}
