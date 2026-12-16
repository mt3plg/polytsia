import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data/models/models.dart';
import '../../core/data/repositories/booking_repository.dart';
import '../../core/data/storage/preferences_store.dart';
import '../../core/services/analytics_service.dart';
import '../../core/services/clock.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/brand_switch.dart';
import '../../core/widgets/equipment_illustration.dart';
import '../../core/widgets/form_message.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/notice.dart';
import '../../core/widgets/occupancy_bar.dart';
import '../../core/widgets/round_icon_button.dart';
import '../profile/bloc/profile_bloc.dart';
import 'bloc/booking_form_cubit.dart';

// модальний аркуш створення або зміни бронювання. повертає true, якщо щось записали
Future<bool> showBookingSheet(BuildContext context, {required Equipment equipment, Booking? editing}) async {
  final profile = context.read<ProfileBloc>().state;
  final user = profile.user;
  if (user == null) return false;
  final saved = await showModalBottomSheet<BookingStatus>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.paper,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => BlocProvider(
      // cubit живе рівно стільки, скільки відкритий аркуш
      create: (ctx) => BookingFormCubit(
        repository: ctx.read<BookingRepository>(),
        equipment: equipment,
        user: user,
        userGroup: profile.details.group,
        editing: editing,
        preferences: ctx.read<PreferencesStore>(),
        clock: ctx.read<Clock>(),
        analytics: ctx.read<AnalyticsService>(),
      ),
      child: const _BookingForm(),
    ),
  );
  if (saved == null || !context.mounted) return false;
  showNotice(context, switch (saved) {
    // підтверджене знову чекає на лаборанта, бо змінили час
    BookingStatus.pending when editing != null && editing.status != BookingStatus.pending =>
      'Зміни надіслано лаборанту на підтвердження.',
    _ when editing != null => 'Бронювання змінено.',
    BookingStatus.pending => 'Заявку надіслано. Лаборант підтвердить її найближчим часом.',
    _ => 'Заброньовано! ${equipment.name} чекає на вас.',
  });
  return true;
}

class _BookingForm extends StatelessWidget {
  const _BookingForm();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BookingFormCubit, BookingFormState>(
      listenWhen: (prev, next) => prev.status != next.status && next.status == BookingFormStatus.success,
      listener: (context, state) => Navigator.of(context).pop(state.resultStatus),
      builder: (context, state) {
        final cubit = context.read<BookingFormCubit>();
        final e = state.equipment;
        final problem = state.problem;
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(color: AppColors.ink3, borderRadius: BorderRadius.circular(3)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.l, 12, AppSpacing.l, 0),
              child: SizedBox(
                height: 44,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: RoundIconButton(
                        icon: 'x',
                        tooltip: 'Закрити',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    Text(
                      state.isEditing ? 'Зміна бронювання' : 'Бронювання',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.l, 18, AppSpacing.l, AppSpacing.l),
                children: [
                  Row(
                    children: [
                      EquipmentIllustration(
                        kind: e.illustration,
                        background: e.background,
                        photoUrl: e.cover?.thumbUrl,
                        size: 64,
                        radius: 16,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 2),
                            Text(
                              '${e.code} · видача ${e.room}',
                              style: AppTextStyles.mono(size: 13, color: AppColors.ink2).copyWith(letterSpacing: 0),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  MonoLabel('Дата · ${Dates.monthsNominative[state.day.month - 1]}', size: 12),
                  const SizedBox(height: 10),
                  _DayStrip(state: state, onSelect: cubit.selectDay),
                  const SizedBox(height: 22),
                  const MonoLabel('Час', size: 12),
                  const SizedBox(height: 6),
                  _TimeRow(state: state),
                  const SizedBox(height: 12),
                  OccupancyBar(day: state.day, busy: state.othersOn(state.day), selection: (state.start, state.end)),
                  const SizedBox(height: 22),
                  const MonoLabel('Мета', size: 12),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in BookingPurpose.all)
                        ChoicePill(label: p, selected: state.purpose == p, onTap: () => cubit.setPurpose(p)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _NoteField(initial: state.note, onChanged: cubit.setNote),
                  const SizedBox(height: 16),
                  SwitchCard(
                    icon: const AppIcon('bell-ring', size: 22),
                    label: 'Нагадати за 30 хв',
                    value: state.remind,
                    onChanged: cubit.setRemind,
                  ),
                  const SizedBox(height: 16),
                  _Verdict(problem: problem, maxDays: e.maxDays),
                  if (state.error != null) ...[const SizedBox(height: 12), FormMessage(state.error!)],
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.l, 6, AppSpacing.l, 10),
                child: AppButton(
                  label: _confirmLabel(state),
                  variant: AppButtonVariant.accent,
                  loading: state.status == BookingFormStatus.submitting,
                  onPressed: problem == null ? cubit.submit : null,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // «Підтвердити · 12 лист., 10–14»
  static String _confirmLabel(BookingFormState s) {
    String h(DateTime d) => d.minute == 0 ? '${d.hour}' : Dates.time(d);
    final verb = s.isEditing ? 'Зберегти' : 'Підтвердити';
    if (!Dates.sameDay(s.start, s.end)) {
      return '$verb · ${Dates.dayMonthShort(s.start)} – ${Dates.dayMonthShort(s.end)}';
    }
    return '$verb · ${Dates.dayMonthShort(s.start)}, ${h(s.start)}–${h(s.end)}';
  }
}

class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.state, required this.onSelect});

  final BookingFormState state;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final d in state.days) ...[
        if (d != state.days.first) const SizedBox(width: 6),
        Expanded(
          child: _DayTile(
            day: d,
            selected: Dates.sameDay(d, state.day),
            dots: state.othersOn(d).length,
            onTap: () => onSelect(d),
          ),
        ),
      ],
    ],
  );
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.day, required this.selected, required this.dots, required this.onTap});

  final DateTime day;
  final bool selected;
  final int dots;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '${Dates.weekdays[day.weekday - 1]}, ${Dates.dayMonth(day)}${dots > 0 ? ', є бронювання' : ''}',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 74,
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: selected ? null : Border.all(color: AppColors.line),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              Dates.weekdaysShort[day.weekday - 1].toUpperCase(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.ink3 : AppColors.ink2,
              ),
            ),
            Text(
              '${day.day}',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : AppColors.ink,
              ),
            ),
            SizedBox(
              height: 6,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < dots.clamp(0, 3); i++)
                    Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: const BoxDecoration(color: AppColors.warn, shape: BoxShape.circle),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// «10:00 › 14:00   4 год»: натискання відкриває системне колесо вибору часу
class _TimeRow extends StatelessWidget {
  const _TimeRow({required this.state});

  final BookingFormState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BookingFormCubit>();
    const big = TextStyle(fontSize: 40, fontWeight: FontWeight.w800, letterSpacing: -1);
    return Row(
      children: [
        // на вузькому екрані або з датою кінця час зменшується, а не вилазить за край
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _TimeButton(
                  label: Dates.time(state.start),
                  semantics: 'Початок ${Dates.time(state.start)}',
                  style: big,
                  onTap: () async {
                    final picked = await _pick(context, state.start, mode: CupertinoDatePickerMode.time);
                    if (picked != null) cubit.setStart(picked);
                  },
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: AppIcon('chevron-right', size: 22, color: AppColors.ink3),
                ),
                _TimeButton(
                  label: Dates.sameDay(state.start, state.end)
                      ? Dates.time(state.end)
                      : '${Dates.dayMonthShort(state.end)} ${Dates.time(state.end)}',
                  semantics: 'Кінець ${Dates.time(state.end)}',
                  style: Dates.sameDay(state.start, state.end) ? big : big.copyWith(fontSize: 24),
                  onTap: () async {
                    // кінець можна перенести на інший день, але не далі ліміту
                    final picked = await _pick(
                      context,
                      state.end,
                      mode: CupertinoDatePickerMode.dateAndTime,
                      min: state.start.add(const Duration(minutes: 30)),
                      max: state.start.add(Duration(days: state.equipment.maxDays)),
                    );
                    if (picked != null) cubit.setEnd(picked);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(color: AppColors.accentTint, borderRadius: BorderRadius.circular(16)),
          child: Text(
            Dates.duration(state.duration),
            style: const TextStyle(color: AppColors.accent, fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  static DateTime _align(DateTime d) => DateTime(d.year, d.month, d.day, d.hour, d.minute - d.minute % 15);

  static Future<DateTime?> _pick(
    BuildContext context,
    DateTime initial, {
    required CupertinoDatePickerMode mode,
    DateTime? min,
    DateTime? max,
  }) {
    final start = _align(initial);
    final lo = min == null ? null : _align(min.add(const Duration(minutes: 14)));
    var value = lo != null && start.isBefore(lo) ? lo : start;
    return showCupertinoModalPopup<DateTime>(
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
                  mode: mode,
                  use24hFormat: true,
                  minuteInterval: 15,
                  initialDateTime: value,
                  minimumDate: lo,
                  maximumDate: max == null ? null : _align(max),
                  onDateTimeChanged: (d) => value = d,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeButton extends StatelessWidget {
  const _TimeButton({required this.label, required this.semantics, required this.style, required this.onTap});

  final String label;
  final String semantics;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$semantics, змінити',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: Text(label, style: style),
    ),
  );
}

class _NoteField extends StatefulWidget {
  const _NoteField({required this.initial, required this.onChanged});

  final String initial;
  final ValueChanged<String> onChanged;

  @override
  State<_NoteField> createState() => _NoteFieldState();
}

class _NoteFieldState extends State<_NoteField> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    onChanged: widget.onChanged,
    maxLength: 80,
    textCapitalization: TextCapitalization.sentences,
    decoration: InputDecoration(
      hintText: 'Коментар для лаборанта (необов’язково)',
      hintStyle: const TextStyle(color: AppColors.ink3),
      counterText: '',
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.field),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.field),
        borderSide: const BorderSide(color: AppColors.ink, width: 1.4),
      ),
    ),
  );
}

// зелений рядок «перетинів немає» або пояснення, що не так
class _Verdict extends StatelessWidget {
  const _Verdict({required this.problem, required this.maxDays});

  final String? problem;
  final int maxDays;

  @override
  Widget build(BuildContext context) {
    final ok = problem == null;
    final color = ok ? AppColors.ok : AppColors.bad;
    return Semantics(
      liveRegion: true,
      child: Row(
        children: [
          AppIcon(ok ? 'circle-check' : 'triangle-alert', size: 22, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              ok ? 'Перетинів немає · у межах ліміту ${Dates.days(maxDays)}' : problem!,
              style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
