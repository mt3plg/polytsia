import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/routes.dart';
import '../../core/data/models/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/equipment_illustration.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_header.dart';
import '../catalog/bloc/catalog_bloc.dart';

// увесь каталог для лаборанта, разом зі списаним. пошук тут свій, ефемерний — не чіпає фільтри каталогу
class AdminEquipmentScreen extends StatefulWidget {
  const AdminEquipmentScreen({super.key});

  @override
  State<AdminEquipmentScreen> createState() => _AdminEquipmentScreenState();
}

class _AdminEquipmentScreenState extends State<AdminEquipmentScreen> {
  String _query = '';

  static Color _stateColor(EquipmentState s) => switch (s) {
    EquipmentState.available => AppColors.ok,
    EquipmentState.service => AppColors.bad,
    EquipmentState.decommissioned => AppColors.ink3,
  };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CatalogBloc>().state;
    final q = _query.trim().toLowerCase();
    final items = state.equipment
        .where((e) => q.isEmpty || e.name.toLowerCase().contains(q) || e.code.toLowerCase().contains(q))
        .toList();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CompactHeader(
              title: 'Обладнання',
              trailing: RoundIconButton(
                icon: 'plus',
                filled: true,
                tooltip: 'Додати обладнання',
                onPressed: () => Navigator.of(context).pushNamed(AppRoutes.adminEquipmentEdit),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, AppSpacing.s),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Пошук за назвою або номером',
                  hintStyle: const TextStyle(color: AppColors.ink3),
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(left: 14, right: 10),
                    child: AppIcon('search', size: 20, color: AppColors.ink2),
                  ),
                  prefixIconConstraints: const BoxConstraints(minHeight: 20),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.ink),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l + 2, vertical: 4),
              child: Row(
                children: [
                  MonoLabel('Усього: ${state.equipment.length}'),
                  const Spacer(),
                  MonoLabel('На сервісі: ${state.equipment.where((e) => e.state == EquipmentState.service).length}'),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? const Center(child: Text('Нічого не знайдено', style: AppTextStyles.secondary))
                  // ListView.builder: каталог кафедри може мати сотні позицій
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(AppSpacing.l, 8, AppSpacing.l, AppSpacing.xl),
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final e = items[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Material(
                            color: AppColors.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                              side: const BorderSide(color: AppColors.line),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () =>
                                  Navigator.of(context).pushNamed(AppRoutes.adminEquipmentEdit, arguments: e.id),
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Row(
                                  children: [
                                    EquipmentIllustration(
                                      kind: e.illustration,
                                      background: e.background,
                                      photoUrl: e.cover?.thumbUrl,
                                      size: 52,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            e.name,
                                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${e.code} · ${e.category}',
                                            style: AppTextStyles.mono(size: 12).copyWith(letterSpacing: 0),
                                          ),
                                        ],
                                      ),
                                    ),
                                    StatusStamp(e.state.label, color: _stateColor(e.state)),
                                    const SizedBox(width: 6),
                                    const AppIcon('chevron-right', size: 16, color: AppColors.ink3),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
