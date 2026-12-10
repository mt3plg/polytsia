// дати українською без intl: «чт, 14 лист.», «14 листопада», «09:00»
abstract final class Dates {
  static const weekdaysShort = ['пн', 'вт', 'ср', 'чт', 'пт', 'сб', 'нд'];
  static const weekdays = ['понеділок', 'вівторок', 'середа', 'четвер', 'пʼятниця', 'субота', 'неділя'];
  static const months = [
    'січня',
    'лютого',
    'березня',
    'квітня',
    'травня',
    'червня',
    'липня',
    'серпня',
    'вересня',
    'жовтня',
    'листопада',
    'грудня',
  ];
  static const monthsShort = [
    'січ.',
    'лют.',
    'бер.',
    'квіт.',
    'трав.',
    'черв.',
    'лип.',
    'серп.',
    'вер.',
    'жовт.',
    'лист.',
    'груд.',
  ];
  static const monthsNominative = [
    'січень',
    'лютий',
    'березень',
    'квітень',
    'травень',
    'червень',
    'липень',
    'серпень',
    'вересень',
    'жовтень',
    'листопад',
    'грудень',
  ];

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  static String two(int v) => v.toString().padLeft(2, '0');

  static String time(DateTime d) => '${two(d.hour)}:${two(d.minute)}';

  // 10:00 → 14:00, або з датою, якщо кінець в інший день
  static String range(DateTime from, DateTime to) =>
      sameDay(from, to) ? '${time(from)} → ${time(to)}' : '${time(from)} → ${dayMonthShort(to)}, ${time(to)}';

  static String dayMonth(DateTime d) => '${d.day} ${months[d.month - 1]}';

  static String dayMonthShort(DateTime d) => '${d.day} ${monthsShort[d.month - 1]}';

  // «чт, 14 лист.»
  static String weekdayDayMonth(DateTime d) => '${weekdaysShort[d.weekday - 1]}, ${dayMonthShort(d)}';

  // «сьогодні», «завтра» або «чт, 14 лист.»
  static String relativeDay(DateTime d, DateTime now) {
    final diff = dateOnly(d).difference(dateOnly(now)).inDays;
    return switch (diff) {
      0 => 'сьогодні',
      1 => 'завтра',
      -1 => 'вчора',
      _ => weekdayDayMonth(d),
    };
  }

  // «4 год», «1 год 30 хв», «2 доби»
  static String duration(Duration d) {
    if (d.inMinutes <= 0) return '0 хв';
    if (d.inHours >= 24 && d.inMinutes % (24 * 60) == 0) return '${d.inDays} ${_days(d.inDays)}';
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h == 0) return '$m хв';
    return m == 0 ? '$h год' : '$h год $m хв';
  }

  static String days(int n) => '$n ${_days(n)}';

  static String _days(int n) {
    final mod10 = n % 10, mod100 = n % 100;
    if (mod10 == 1 && mod100 != 11) return 'доба';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) return 'доби';
    return 'діб';
  }

  // «ще 3 год 12 хв» до повернення
  static String remaining(DateTime end, DateTime now) {
    final left = end.difference(now);
    if (left.isNegative) return 'прострочено на ${duration(-left)}';
    return 'ще ${duration(Duration(minutes: left.inMinutes))}';
  }

  // «2 хв тому», «3 год тому», «вчора»
  static String ago(DateTime d, DateTime now) {
    final diff = now.difference(d);
    if (diff.inMinutes < 1) return 'щойно';
    if (diff.inMinutes < 60) return '${diff.inMinutes} хв тому';
    if (diff.inHours < 24 && sameDay(d, now)) return '${diff.inHours} год тому';
    return relativeDay(d, now);
  }
}
