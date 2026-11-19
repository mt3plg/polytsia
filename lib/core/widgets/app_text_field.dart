import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

/// Стилізоване поле введення з моно-підписом над ним.
///
/// Stateful: пам'ятає фокус (чорна рамка) і стан «показати / приховати пароль».
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.hint,
    this.icon,
    this.controller,
    this.initialValue,
    this.isPassword = false,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
  });

  final String label;
  final String? hint;
  final String? icon;
  final TextEditingController? controller;
  final String? initialValue;
  final bool isPassword;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late final TextEditingController _controller;
  late final bool _ownsController;
  final _focus = FocusNode();
  bool _obscured = true;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? TextEditingController(text: widget.initialValue);
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(widget.label.toUpperCase(), style: AppTextStyles.mono()),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.field),
            border: Border.all(color: focused ? AppColors.ink : AppColors.line, width: focused ? 1.4 : 1),
          ),
          child: Row(
            children: [
              if (widget.icon != null) ...[
                AppIcon(widget.icon!, size: 20, color: AppColors.ink2),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  obscureText: widget.isPassword && _obscured,
                  keyboardType: widget.keyboardType,
                  textInputAction: widget.textInputAction,
                  onChanged: widget.onChanged,
                  style: AppTextStyles.body,
                  decoration: InputDecoration(
                    hintText: widget.hint,
                    hintStyle: const TextStyle(color: AppColors.ink3, fontSize: 17, fontWeight: FontWeight.w400),
                    border: InputBorder.none,
                    isCollapsed: true,
                  ),
                ),
              ),
              if (widget.isPassword)
                IconButton(
                  tooltip: _obscured ? 'Показати пароль' : 'Приховати пароль',
                  onPressed: () => setState(() => _obscured = !_obscured),
                  icon: AppIcon(_obscured ? 'eye-off' : 'eye', size: 20, color: AppColors.ink3),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
