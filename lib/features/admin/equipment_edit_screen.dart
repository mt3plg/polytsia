import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/routes.dart';
import '../../core/data/models/models.dart';
import '../../core/data/repositories/auth_repository.dart';
import '../../core/data/repositories/booking_repository.dart';
import '../../core/data/repositories/category_repository.dart';
import '../../core/data/repositories/equipment_repository.dart';
import '../../core/data/repositories/media_repository.dart';
import '../../core/services/analytics_service.dart';
import '../../core/services/clock.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_photo.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/brand_switch.dart';
import '../../core/widgets/form_message.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/notice.dart';
import '../../core/widgets/round_icon_button.dart';
import '../catalog/bloc/catalog_bloc.dart';
import '../profile/photo_picker.dart';
import 'bloc/equipment_form_bloc.dart';

// створення (equipmentId == null) і редагування речі для лаборанта
class EquipmentEditScreen extends StatelessWidget {
  const EquipmentEditScreen({super.key, this.equipmentId});

  final String? equipmentId;

  @override
  Widget build(BuildContext context) {
    final id = equipmentId;
    final initial = id == null ? null : context.read<CatalogBloc>().state.byId(id);
    if (id != null && initial == null) {
      return const Scaffold(
        body: Center(child: Text('Цієї позиції вже немає', style: AppTextStyles.secondary)),
      );
    }
    final catalog = context.read<CatalogBloc>().state;
    final account = context.read<AuthRepository>().currentUser;
    return BlocProvider(
      create: (context) => EquipmentFormBloc(
        equipmentRepository: context.read<EquipmentRepository>(),
        bookingRepository: context.read<BookingRepository>(),
        mediaRepository: context.read<MediaRepository>(),
        categoryRepository: context.read<CategoryRepository>(),
        // відповідальна особа — лаборант, який вносить річ у каталог
        responsible: initial?.responsible.isNotEmpty == true ? initial!.responsible : (account?.name ?? ''),
        knownCategories: {for (final c in catalog.categoryList) c.name},
        initial: initial,
        clock: context.read<Clock>(),
        analytics: context.read<AnalyticsService>(),
      ),
      child: const _EditView(),
    );
  }
}

class _EditView extends StatefulWidget {
  const _EditView();

  @override
  State<_EditView> createState() => _EditViewState();
}

class _EditViewState extends State<_EditView> {
  static const _kinds = ['camera', 'projector', 'laptop', 'mic', 'headphones', 'vr', 'printer'];
  final _formKey = GlobalKey<FormState>();
  late final Equipment _start = context.read<EquipmentFormBloc>().state.draft;
  late final _name = TextEditingController(text: _start.name);
  late final _code = TextEditingController(text: _start.code);
  late final _summary = TextEditingController(text: _start.summary);
  late final _kit = TextEditingController(text: _start.kit.join(', '));
  late final _room = TextEditingController(text: _start.room);

  @override
  void dispose() {
    for (final c in [_name, _code, _summary, _kit, _room]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    context.read<EquipmentFormBloc>().add(const EquipmentSaveRequested());
  }

  // незбережені зміни не губимо мовчки
  Future<void> _close() async {
    final bloc = context.read<EquipmentFormBloc>();
    if (bloc.state.dirty) {
      final drop = await confirmDestructive(
        context,
        title: 'Скасувати зміни?',
        message: 'Внесені зміни не буде збережено.',
        confirm: 'Не зберігати',
        cancel: 'Редагувати далі',
      );
      if (!drop) return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final bloc = context.read<EquipmentFormBloc>();
    final ok = await confirmDestructive(
      context,
      title: 'Видалити з каталогу?',
      message: '${bloc.state.draft.name} зникне з каталогу. Історія бронювань лишиться.',
      confirm: 'Видалити',
      cancel: 'Скасувати',
    );
    if (ok) bloc.add(const EquipmentDeleteRequested());
  }

  // фв-12/фв-14: фото з камери або галереї; у сховище піде під час збереження
  Future<void> _addPhoto() async {
    final bloc = context.read<EquipmentFormBloc>();
    final choice = await PhotoPicker.pick(context, canRemove: false, title: 'Фото обладнання');
    if (choice case PhotoPicked(:final localPath)) bloc.add(EquipmentPhotoAdded(localPath));
  }

  Future<void> _pickCategory(EquipmentFormState state) async {
    final bloc = context.read<EquipmentFormBloc>();
    final catalog = context.read<CatalogBloc>().state;
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _CategorySheet(categories: catalog.categories, current: state.draft.category),
    );
    if (picked == null) return;
    // для існуючої категорії беремо ту саму ілюстрацію, що в інших речей
    final sample = catalog.equipment.where((e) => e.category == picked).firstOrNull;
    bloc.add(
      EquipmentCategoryChanged(
        picked,
        // іконка категорії з колекції, інакше — як у інших речей цієї категорії
        illustration: state.isNew ? (catalog.categoryNamed(picked)?.icon ?? sample?.illustration) : null,
      ),
    );
  }

  Future<void> _pickServiceDate(DateTime initial) async {
    final bloc = context.read<EquipmentFormBloc>();
    final today = Dates.dateOnly(context.read<Clock>().now());
    var value = initial.isBefore(today) ? today : initial;
    final picked = await showCupertinoModalPopup<DateTime>(
      context: context,
      builder: (ctx) => Container(
        height: 300,
        color: AppColors.surface,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(child: const Text('Скасувати'), onPressed: () => Navigator.pop(ctx)),
                  CupertinoButton(
                    child: const Text('Готово', style: TextStyle(fontWeight: FontWeight.w700)),
                    onPressed: () => Navigator.pop(ctx, value),
                  ),
                ],
              ),
              Expanded(
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime: value,
                  minimumDate: today,
                  maximumDate: today.add(const Duration(days: 365)),
                  onDateTimeChanged: (d) => value = d,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) bloc.add(EquipmentServiceUntilChanged(Dates.dateOnly(picked)));
  }

  void _onStatus(BuildContext context, EquipmentFormState state) {
    final nav = Navigator.of(context);
    if (state.status == EquipmentFormStatus.saved) {
      showNotice(context, state.isNew ? 'Додано в каталог: ${state.draft.name}' : 'Зміни збережено');
      nav.pop();
    } else if (state.status == EquipmentFormStatus.deleted) {
      showNotice(context, 'Видалено з каталогу: ${state.draft.name}');
      // картка видаленої речі вже нічого не покаже — повертаємось до списку
      nav.popUntil((r) => r.settings.name == AppRoutes.adminEquipment || r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<EquipmentFormBloc, EquipmentFormState>(
      listenWhen: (prev, next) => prev.status != next.status,
      listener: _onStatus,
      builder: (context, state) {
        final bloc = context.read<EquipmentFormBloc>();
        final d = state.draft;
        return PopScope(
          canPop: !state.dirty,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _close();
          },
          child: Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, AppSpacing.s),
                    child: SizedBox(
                      height: 44,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: RoundIconButton(icon: 'x', tooltip: 'Закрити', onPressed: _close),
                          ),
                          Text(
                            state.isNew ? 'Нове обладнання' : 'Редагування',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: state.status == EquipmentFormStatus.saving
                                ? const SizedBox.square(
                                    dimension: 44,
                                    child: Center(child: CupertinoActivityIndicator()),
                                  )
                                : RoundIconButton(icon: 'check', filled: true, tooltip: 'Зберегти', onPressed: _save),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Form(
                      key: _formKey,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, AppSpacing.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            MonoLabel('Фото (${state.photos.length}/${Equipment.maxPhotos})', size: 12),
                            const SizedBox(height: 10),
                            _Photos(
                              photos: state.photos,
                              illustration: d.illustration,
                              onAdd: state.canAddPhoto && !state.busy ? _addPhoto : null,
                              onRemove: (i) => bloc.add(EquipmentPhotoRemoved(i)),
                            ),
                            const SizedBox(height: 18),
                            const MonoLabel('Ілюстрація', size: 12),
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 48,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: _kinds.length,
                                separatorBuilder: (_, _) => const SizedBox(width: 8),
                                itemBuilder: (_, i) => _KindTile(
                                  kind: _kinds[i],
                                  selected: d.illustration == _kinds[i],
                                  onTap: () => bloc.add(EquipmentIllustrationChanged(_kinds[i])),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            AppTextField(
                              label: 'Назва',
                              controller: _name,
                              hint: 'Canon EOS R6',
                              textInputAction: TextInputAction.next,
                              validator: EquipmentValidators.name,
                              onChanged: (v) => bloc.add(EquipmentNameChanged(v)),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _CategoryField(value: d.category, onTap: () => _pickCategory(state)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: AppTextField(
                                    label: 'Інв. номер',
                                    controller: _code,
                                    hint: 'ФТ-0142',
                                    textInputAction: TextInputAction.next,
                                    validator: EquipmentValidators.code,
                                    onChanged: (v) => bloc.add(EquipmentCodeChanged(v)),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            AppTextField(
                              label: 'Характеристики',
                              controller: _summary,
                              hint: 'Повнокадрова · 20 Мп · відео 4K',
                              textInputAction: TextInputAction.next,
                              onChanged: (v) => bloc.add(EquipmentSummaryChanged(v)),
                            ),
                            const SizedBox(height: 14),
                            AppTextField(
                              label: 'Комплектація, через кому',
                              controller: _kit,
                              hint: 'Акумулятор, Зарядка',
                              textInputAction: TextInputAction.next,
                              onChanged: (v) => bloc.add(EquipmentKitChanged(v)),
                            ),
                            const SizedBox(height: 22),
                            const MonoLabel('Умови видачі', size: 12),
                            const SizedBox(height: 10),
                            _Conditions(
                              room: _room,
                              equipment: d,
                              onRoom: (v) => bloc.add(EquipmentRoomChanged(v)),
                              onDays: (delta) => bloc.add(EquipmentMaxDaysStepped(delta)),
                              onApproval: (v) => bloc.add(EquipmentApprovalToggled(v)),
                            ),
                            const SizedBox(height: 22),
                            const MonoLabel('Стан', size: 12),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              children: [
                                for (final s in EquipmentState.values)
                                  ChoicePill(
                                    label: s.label,
                                    selected: d.state == s,
                                    onTap: () => bloc.add(EquipmentStateChanged(s)),
                                  ),
                              ],
                            ),
                            if (d.state == EquipmentState.service && d.serviceUntil != null) ...[
                              const SizedBox(height: 12),
                              _RowButton(
                                icon: 'wrench',
                                label: 'Сервіс до',
                                value: Dates.dayMonth(d.serviceUntil!),
                                onTap: () => _pickServiceDate(d.serviceUntil!),
                              ),
                            ],
                            if (state.error != null) ...[const SizedBox(height: 18), FormMessage(state.error!)],
                            const SizedBox(height: 26),
                            if (!state.isNew)
                              AppButton(
                                label: 'Видалити з каталогу',
                                icon: 'trash-2',
                                variant: AppButtonVariant.danger,
                                loading: state.status == EquipmentFormStatus.deleting,
                                onPressed: state.busy ? null : _delete,
                              )
                            else
                              AppButton(
                                label: 'Додати в каталог',
                                variant: AppButtonVariant.accent,
                                loading: state.status == EquipmentFormStatus.saving,
                                onPressed: _save,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Photos extends StatelessWidget {
  const _Photos({required this.photos, required this.illustration, required this.onAdd, required this.onRemove});

  final List<FormPhoto> photos;
  final String illustration;
  final VoidCallback? onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 112,
    child: ListView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      children: [
        for (var i = 0; i < photos.length; i++) ...[
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SizedBox.square(
                  dimension: 112,
                  child: AppPhoto(
                    photos[i].preview,
                    cacheWidth: 336,
                    placeholder: ColoredBox(
                      color: AppColors.line,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: SvgPicture.asset('assets/illustrations/$illustration.svg'),
                      ),
                    ),
                  ),
                ),
              ),
              if (i == 0)
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(6)),
                    child: Text('обкладинка', style: AppTextStyles.mono(size: 9, color: Colors.white)),
                  ),
                ),
              Positioned(
                top: -6,
                right: -6,
                child: Semantics(
                  button: true,
                  label: 'Прибрати фото ${i + 1}',
                  child: GestureDetector(
                    onTap: () => onRemove(i),
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: AppColors.ink,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.paper, width: 2),
                      ),
                      child: const Center(child: AppIcon('x', size: 13, color: Colors.white)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
        ],
        if (onAdd != null)
          Semantics(
            button: true,
            label: 'Додати фото',
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onAdd,
              child: CustomPaint(
                painter: _DashedBorder(),
                child: const SizedBox(
                  width: 112,
                  height: 112,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppIcon('camera', size: 24),
                      SizedBox(height: 8),
                      Text('Додати', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _DashedBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(22)));
    final paint = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 12) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => false;
}

class _KindTile extends StatelessWidget {
  const _KindTile({required this.kind, required this.selected, required this.onTap});

  final String kind;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: 'Ілюстрація $kind',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 48,
        height: 48,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? AppColors.ink : AppColors.line, width: selected ? 2 : 1),
        ),
        child: SvgPicture.asset('assets/illustrations/$kind.svg'),
      ),
    ),
  );
}

// поле-кнопка з тим самим виглядом, що й AppTextField; валідується через FormField
class _CategoryField extends StatelessWidget {
  const _CategoryField({required this.value, required this.onTap});

  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FormField<String>(
    // ключ від значення: після вибору поле перебудовується з новим initialValue
    key: ValueKey(value),
    initialValue: value,
    validator: EquipmentValidators.category,
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text('КАТЕГОРІЯ', style: AppTextStyles.mono()),
        ),
        Semantics(
          button: true,
          label: 'Категорія: ${value.isEmpty ? 'не обрано' : value}',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.field),
                border: Border.all(color: field.hasError ? AppColors.bad : AppColors.line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value.isEmpty ? 'Обрати' : value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.body.copyWith(color: value.isEmpty ? AppColors.ink3 : AppColors.ink),
                    ),
                  ),
                  const AppIcon('chevron-right', size: 18, color: AppColors.ink3),
                ],
              ),
            ),
          ),
        ),
        if (field.hasError)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 6),
            child: Text(
              field.errorText!,
              style: const TextStyle(color: AppColors.bad, fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
      ],
    ),
  );
}

// вибір категорії зі списку або нова
class _CategorySheet extends StatefulWidget {
  const _CategorySheet({required this.categories, required this.current});

  final List<String> categories;
  final String current;

  @override
  State<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends State<_CategorySheet> {
  final _new = TextEditingController();
  final _key = GlobalKey<FormState>();

  @override
  void dispose() {
    _new.dispose();
    super.dispose();
  }

  void _addNew() {
    if (!_key.currentState!.validate()) return;
    final name = _new.text.trim();
    final existing = widget.categories.where((c) => c.toLowerCase() == name.toLowerCase()).firstOrNull;
    Navigator.of(context).pop(existing ?? '${name[0].toUpperCase()}${name.substring(1)}');
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.l, 0, AppSpacing.l, AppSpacing.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Категорія', style: AppTextStyles.section, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in widget.categories)
                  ChoicePill(label: c, selected: c == widget.current, onTap: () => Navigator.of(context).pop(c)),
              ],
            ),
            const SizedBox(height: 20),
            Form(
              key: _key,
              child: AppTextField(
                label: 'Нова категорія',
                hint: 'Наприклад, Дрон',
                controller: _new,
                textInputAction: TextInputAction.done,
                validator: EquipmentValidators.category,
                onSubmitted: (_) => _addNew(),
              ),
            ),
            const SizedBox(height: 12),
            AppButton(label: 'Додати категорію', variant: AppButtonVariant.ghost, onPressed: _addNew),
          ],
        ),
      ),
    ),
  );
}

class _Conditions extends StatelessWidget {
  const _Conditions({
    required this.room,
    required this.equipment,
    required this.onRoom,
    required this.onDays,
    required this.onApproval,
  });

  final TextEditingController room;
  final Equipment equipment;
  final ValueChanged<String> onRoom;
  final ValueChanged<int> onDays;
  final ValueChanged<bool> onApproval;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.pass),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Row(
            children: [
              const AppIcon('map-pin', size: 22),
              const SizedBox(width: 14),
              const Text('Місце', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: room,
                  onChanged: onRoom,
                  textAlign: TextAlign.right,
                  validator: EquipmentValidators.room,
                  autovalidateMode: AutovalidateMode.onUnfocus,
                  style: AppTextStyles.mono(size: 16, color: AppColors.ink2).copyWith(letterSpacing: 0),
                  decoration: const InputDecoration(
                    hintText: 'ауд. 214',
                    border: InputBorder.none,
                    errorStyle: TextStyle(color: AppColors.bad, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, indent: 52, color: AppColors.line),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              const AppIcon('clock', size: 22),
              const SizedBox(width: 14),
              const Expanded(
                child: Text('Макс. термін', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              ),
              _Stepper(
                label: Dates.days(equipment.maxDays),
                onMinus: equipment.maxDays > 1 ? () => onDays(-1) : null,
                onPlus: equipment.maxDays < 14 ? () => onDays(1) : null,
              ),
            ],
          ),
        ),
        const Divider(height: 1, indent: 52, color: AppColors.line),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              const AppIcon('shield-check', size: 22),
              const SizedBox(width: 14),
              const Expanded(
                child: Text('Потребує підтвердження', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              ),
              BrandSwitch(value: equipment.requiresApproval, onChanged: onApproval, label: 'Потребує підтвердження'),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.label, required this.onMinus, required this.onPlus});

  final String label;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) => Container(
    height: 42,
    decoration: BoxDecoration(
      color: AppColors.paper,
      borderRadius: BorderRadius.circular(21),
      border: Border.all(color: AppColors.line),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Менше',
          onPressed: onMinus,
          icon: AppIcon('minus', size: 18, color: onMinus == null ? AppColors.ink3 : AppColors.ink),
        ),
        Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        IconButton(
          tooltip: 'Більше',
          onPressed: onPlus,
          icon: AppIcon('plus', size: 18, color: onPlus == null ? AppColors.ink3 : AppColors.ink),
        ),
      ],
    ),
  );
}

class _RowButton extends StatelessWidget {
  const _RowButton({required this.icon, required this.label, required this.value, required this.onTap});

  final String icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.card),
      side: const BorderSide(color: AppColors.line),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: SizedBox(
        height: 54,
        child: Row(
          children: [
            const SizedBox(width: 16),
            AppIcon(icon, size: 22, color: AppColors.bad),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            ),
            Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(width: 8),
            const AppIcon('chevron-right', size: 16, color: AppColors.ink3),
            const SizedBox(width: 14),
          ],
        ),
      ),
    ),
  );
}
