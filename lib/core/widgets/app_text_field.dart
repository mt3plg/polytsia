import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

// поле з підписом зверху, вміє показувати/ховати пароль.
// всередині TextFormField, тому працює з Form і validator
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
    this.validator,
    this.readOnly = false,
    this.autofillHints,
    this.onSubmitted,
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
  final FormFieldValidator<String>? validator;
  final bool readOnly;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _obscured = true;
  final _fieldKey = GlobalKey<FormFieldState<String>>();

  // якщо під полем уже висить помилка — перевіряємо знову на кожну зміну,
  // щоб вона зникла, щойно введене стало правильним
  void _changed(String value) {
    final field = _fieldKey.currentState;
    if (field != null && field.hasError) field.validate();
    widget.onChanged?.call(value);
  }

  static OutlineInputBorder _border(Color color, [double width = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.field),
    borderSide: BorderSide(color: color, width: width),
  );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(widget.label.toUpperCase(), style: AppTextStyles.mono()),
        ),
        TextFormField(
          key: _fieldKey,
          controller: widget.controller,
          initialValue: widget.controller == null ? widget.initialValue : null,
          obscureText: widget.isPassword && _obscured,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          onChanged: _changed,
          onFieldSubmitted: widget.onSubmitted,
          validator: widget.validator,
          readOnly: widget.readOnly,
          autofillHints: widget.autofillHints,
          // помилка з’являється після першої спроби відправити, далі оновлюється під час введення
          autovalidateMode: AutovalidateMode.onUnfocus,
          style: AppTextStyles.body.copyWith(color: widget.readOnly ? AppColors.ink2 : AppColors.ink),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: const TextStyle(color: AppColors.ink3, fontSize: 17, fontWeight: FontWeight.w400),
            filled: true,
            fillColor: widget.readOnly ? AppColors.paper : AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            isDense: true,
            prefixIcon: widget.icon == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(left: 14, right: 10),
                    child: AppIcon(widget.icon!, size: 20, color: AppColors.ink2),
                  ),
            prefixIconConstraints: const BoxConstraints(minHeight: 20),
            // ExcludeFocus: «далі» на клавіатурі має стрибати в наступне поле, а не на око
            suffixIcon: widget.isPassword
                ? ExcludeFocus(
                    child: IconButton(
                      tooltip: _obscured ? 'Показати пароль' : 'Приховати пароль',
                      onPressed: () => setState(() => _obscured = !_obscured),
                      icon: AppIcon(_obscured ? 'eye-off' : 'eye', size: 20, color: AppColors.ink3),
                    ),
                  )
                : null,
            errorMaxLines: 2,
            errorStyle: const TextStyle(color: AppColors.bad, fontSize: 13, fontWeight: FontWeight.w500),
            enabledBorder: _border(AppColors.line),
            focusedBorder: _border(widget.readOnly ? AppColors.line : AppColors.ink, 1.4),
            errorBorder: _border(AppColors.bad),
            focusedErrorBorder: _border(AppColors.bad, 1.4),
          ),
        ),
      ],
    );
  }
}
