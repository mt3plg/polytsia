import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/data/models/models.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/dates.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_icon.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/equipment_illustration.dart';
import '../../core/widgets/labels.dart';
import '../../core/widgets/notice.dart';
import '../../core/widgets/occupancy_bar.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/segment_tabs.dart';
import '../../core/widgets/user_avatar.dart';
import '../scanner/scan_screen.dart';
import 'bloc/requests_bloc.dart';

// заявки для лаборанта: нові → підтверджені → видані
class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen> {
  int _tab = 0;

  Future<void> _scan() async {
    final bloc = context.read<RequestsBloc>();
    final raw = await ScanScreen.open(
      context,
      title: 'Видача за QR-кодом',
      hint: 'Наведіть камеру на QR-код у пропуску користувача',
      manualLabel: 'Код бронювання',
    );
    if (raw == null || !mounted) return;
    bloc.add(RequestScanned(raw));
    setState(() => _tab = 2);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RequestsBloc, RequestsState>(
      // результат кожної дії показуємо один раз
      listenWhen: (prev, next) => next.notice != null && prev.notice != next.notice,
      listener: (context, state) => showNotice(context, state.notice!.text, error: state.notice!.error),
      builder: (context, state) {
        final lists = [state.pending, state.confirmed, state.issued];
        final items = lists[_tab];
        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                CompactHeader(
                  title: 'Заявки',
                  // фв-13: під час видачі лаборант сканує qr з пропуску користувача
                  trailing: RoundIconButton(icon: 'qr-code', tooltip: 'Сканувати QR', onPressed: _scan),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.l, AppSpacing.s, AppSpacing.l, AppSpacing.m),
                  child: SegmentTabs(
                    labels: const ['Нові', 'Підтверджені', 'Видача'],
                    index: _tab,
                    badges: {0: state.pending.length},
                    onChanged: (i) => setState(() => _tab = i),
                  ),
                ),
                Expanded(
                  child: state.status != RequestsStatus.ready
                      ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                      : items.isEmpty
                      ? Center(
                          child: Text(
                            const ['Нових заявок немає', 'Немає підтверджених', 'Нічого не видано'][_tab],
                            style: AppTextStyles.secondary,
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(AppSpacing.l, 0, AppSpacing.l, AppSpacing.xl),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 14),
                          itemBuilder: (context, i) => _RequestCard(booking: items[i], state: state),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.booking, required this.state});

  final Booking booking;
  final RequestsState state;

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  void _decide(BuildContext context, RequestDecision d, {String? reason}) =>
      context.read<RequestsBloc>().add(RequestDecisionMade(booking.id, d, reason: reason));

  Future<void> _reject(BuildContext context) async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.paper,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => const _RejectSheet(),
    );
    if (reason != null && context.mounted) _decide(context, RequestDecision.reject, reason: reason);
  }

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final e = state.equipmentOf(b);
    final conflicts = b.status == BookingStatus.pending ? state.conflictsOf(b) : const <Booking>[];
    final busy = state.busy.contains(b.id);
    final overdue = b.isOverdue(state.now);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pass),
        border: Border.all(color: overdue ? AppColors.bad : AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              UserAvatar(initials: _initials(b.userName), size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.userName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    Text(
                      [if (b.userGroup.isNotEmpty) b.userGroup, Dates.ago(b.createdAt, state.now)].join(' · '),
                      style: AppTextStyles.mono(size: 12, color: AppColors.ink2).copyWith(letterSpacing: 0),
                    ),
                  ],
                ),
              ),
              if (e != null)
                EquipmentIllustration(
                  kind: e.illustration,
                  background: e.background,
                  photoUrl: e.cover?.thumbUrl,
                  size: 44,
                  radius: 12,
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '${e?.name ?? 'Видалена позиція'} · ${Dates.relativeDay(b.start, state.now)}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            '${Dates.range(b.start, b.end)} · ${Dates.duration(b.duration)} · ${b.purpose}',
            style: AppTextStyles.mono(size: 13, color: AppColors.ink2).copyWith(letterSpacing: 0),
          ),
          const SizedBox(height: 10),
          OccupancyBar(day: b.start, busy: state.sameDay(b), selection: (b.start, b.end), height: 30),
          if (conflicts.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final c in conflicts)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    const AppIcon('triangle-alert', size: 18, color: AppColors.bad),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Перетин ${Dates.time(c.start)}–${Dates.time(c.end)} з іншим бронюванням (${c.status.label.toLowerCase()})',
                        style: const TextStyle(color: AppColors.bad, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (overdue) ...[
            const SizedBox(height: 10),
            const Row(
              children: [
                AppIcon('triangle-alert', size: 18, color: AppColors.bad),
                SizedBox(width: 8),
                Text(
                  'Термін повернення минув',
                  style: TextStyle(color: AppColors.bad, fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ],
          if (b.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              decoration: const BoxDecoration(
                border: Border(left: BorderSide(color: AppColors.line, width: 3)),
              ),
              child: Text(
                '«${b.note}»',
                style: const TextStyle(fontSize: 15, fontStyle: FontStyle.italic, color: AppColors.ink2),
              ),
            ),
          ],
          const SizedBox(height: 14),
          ...switch (b.status) {
            BookingStatus.pending => [
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Відхилити',
                      variant: AppButtonVariant.ghost,
                      onPressed: busy ? null : () => _reject(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      label: 'Підтвердити',
                      loading: busy,
                      onPressed: busy ? null : () => _decide(context, RequestDecision.approve),
                    ),
                  ),
                ],
              ),
            ],
            BookingStatus.confirmed => [
              AppButton(
                label: 'Видати',
                icon: 'qr-code',
                variant: AppButtonVariant.accent,
                loading: busy,
                onPressed: busy ? null : () => _decide(context, RequestDecision.issue),
              ),
            ],
            BookingStatus.issued => [
              AppButton(
                label: 'Прийняти повернення',
                icon: 'circle-check',
                loading: busy,
                onPressed: busy ? null : () => _decide(context, RequestDecision.complete),
              ),
            ],
            _ => const <Widget>[],
          },
        ],
      ),
    );
  }
}

// причина відмови: готові варіанти або свій текст
class _RejectSheet extends StatefulWidget {
  const _RejectSheet();

  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<_RejectSheet> {
  static const _presets = ['Перетин з іншим бронюванням', 'Обладнання на сервісі', 'Недостатньо підстав'];
  final _key = GlobalKey<FormState>();
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    if (_key.currentState!.validate()) Navigator.of(context).pop(_text.text.trim());
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.l, 0, AppSpacing.l, AppSpacing.l),
        child: Form(
          key: _key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Причина відмови', style: AppTextStyles.section, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in _presets)
                    ChoicePill(label: p, selected: _text.text == p, onTap: () => setState(() => _text.text = p)),
                ],
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Коментар для користувача',
                controller: _text,
                hint: 'Чому заявку відхилено',
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
                validator: (v) {
                  final t = v?.trim() ?? '';
                  if (t.isEmpty) return 'Вкажіть причину';
                  if (t.length > 120) return 'Не більше 120 символів';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              AppButton(label: 'Відхилити заявку', variant: AppButtonVariant.danger, onPressed: _submit),
            ],
          ),
        ),
      ),
    ),
  );
}
