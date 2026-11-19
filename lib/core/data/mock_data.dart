import '../theme/app_colors.dart';
import 'models.dart';

/// Захардкоджені дані для екранів без бізнес-логіки (ЛР3).
/// У наступних роботах їх замінять дані з Firebase.
abstract final class MockData {
  static const user = UserProfile(
    fullName: 'Олександр Коваленко',
    vocativeName: 'Олександре',
    initials: 'ОК',
    group: 'ПЗ-33',
    role: 'студент',
    email: 'o.kovalenko@lpnu.ua',
    passId: 'ID 2026-0331',
    activeCount: 1,
    completedCount: 12,
    overdueCount: 0,
    isAdmin: true,
  );

  static const camera = Equipment(
    name: 'Canon EOS R6',
    category: 'Фотокамера',
    code: 'ФТ-0142',
    illustration: 'camera',
    background: AppColors.sky,
    room: 'ауд. 214',
  );
  static const projector = Equipment(
    name: 'Epson EB-X49',
    category: 'Проєктор',
    code: 'ПР-0031',
    illustration: 'projector',
    background: AppColors.sage,
    room: 'ауд. 101',
    availability: 'До 17:00',
    availabilityColor: AppColors.warn,
  );
  static const laptop = Equipment(
    name: 'MacBook Air M3',
    category: 'Ноутбук',
    code: 'НБ-0207',
    illustration: 'laptop',
    background: AppColors.lilac,
    room: 'ауд. 305',
  );
  static const mic = Equipment(
    name: 'Rode NT-USB',
    category: 'Мікрофон',
    code: 'АУ-0088',
    illustration: 'mic',
    background: AppColors.blush,
    room: 'студія 12',
  );
  static const headphones = Equipment(
    name: 'Sony WH-1000XM5',
    category: 'Навушники',
    code: 'АУ-0112',
    illustration: 'headphones',
    background: AppColors.sand,
    room: 'студія 12',
  );
  static const vr = Equipment(
    name: 'Meta Quest 3',
    category: 'VR-шолом',
    code: 'VR-0004',
    illustration: 'vr',
    background: AppColors.lilac,
    room: 'ауд. 220',
    availability: 'До пт, 12:00',
    availabilityColor: AppColors.warn,
  );
  static const printer = Equipment(
    name: 'Prusa MK4',
    category: '3D-принтер',
    code: 'ЛБ-0019',
    illustration: 'printer',
    background: AppColors.stone,
    room: 'ауд. 410',
    availability: 'Сервіс до 20.11',
    availabilityColor: AppColors.bad,
  );

  static const catalog = [camera, projector, printer, vr, mic, headphones, laptop];
  static const availableNow = [laptop, headphones, mic];

  /// Активне бронювання на головному екрані.
  static const activeEquipment = camera;
  static const activeReturnAt = '18:00';
  static const activeRemaining = 'ще 3 год 12 хв';

  static const bookings = [
    Booking(equipment: camera, weekday: 'Сьогодні', day: '19', time: '10:00 → 18:00', status: 'Видано', statusColor: AppColors.accent),
    Booking(equipment: projector, weekday: 'ЧТ', day: '26', time: '09:00 → 11:00', status: 'Підтверджено', statusColor: AppColors.ok),
    Booking(equipment: mic, weekday: 'НД', day: '29', time: '13:00 → 15:00', status: 'Очікує', statusColor: AppColors.warn),
  ];
}
