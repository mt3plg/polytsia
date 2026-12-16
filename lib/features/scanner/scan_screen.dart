import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/code_scanner.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/round_icon_button.dart';

// сканування камерою (фв-5: штрихкод інвентарної бірки, фв-13: qr бронювання під час видачі).
// повертає прочитаний рядок або null, якщо закрили
class ScanScreen extends StatelessWidget {
  const ScanScreen({super.key, required this.title, required this.hint, required this.manualLabel});

  final String title;
  final String hint;

  // що просити ввести, якщо мітка пошкоджена або камери немає
  final String manualLabel;

  static Future<String?> open(
    BuildContext context, {
    required String title,
    required String hint,
    required String manualLabel,
  }) => Navigator.of(context).push<String>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => ScanScreen(title: title, hint: hint, manualLabel: manualLabel),
    ),
  );

  Future<void> _manual(BuildContext context) async {
    final controller = TextEditingController();
    final value = await showCupertinoDialog<String>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(manualLabel),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            onSubmitted: (v) => Navigator.pop(ctx, v),
          ),
        ),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(ctx), child: const Text('Скасувати')),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Готово'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null && value.trim().isNotEmpty && context.mounted) Navigator.of(context).pop(value.trim());
  }

  @override
  Widget build(BuildContext context) {
    final scanner = context.read<CodeScanner>();
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: Stack(
        fit: StackFit.expand,
        children: [
          scanner.build(context, onCode: (code) => Navigator.of(context).pop(code)),
          // рамка, куди навести мітку
          IgnorePointer(
            child: Center(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.accent, width: 3),
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                children: [
                  Row(
                    children: [
                      RoundIconButton(icon: 'x', tooltip: 'Закрити', onPressed: () => Navigator.of(context).pop()),
                      Expanded(
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 44),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    hint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Ввести вручну',
                    icon: 'pencil',
                    variant: AppButtonVariant.ghost,
                    onPressed: () => _manual(context),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
