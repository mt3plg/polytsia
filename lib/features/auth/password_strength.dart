import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/labels.dart';
import 'password_rules.dart';

// смужка + підпис, однаково в реєстрації і зміні пароля
class PasswordStrength extends StatelessWidget {
  const PasswordStrength({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final level = PasswordRules.strength(password);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StrengthBar(level: level),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: password.isEmpty
                  ? const Text('Надійність з’явиться під час введення', style: AppTextStyles.small)
                  : Text(
                      PasswordRules.label(level),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: level >= 3 ? AppColors.ok : AppColors.ink2,
                      ),
                    ),
            ),
            Text('$level / 4', style: AppTextStyles.mono(size: 13).copyWith(letterSpacing: 0)),
          ],
        ),
      ],
    );
  }
}
