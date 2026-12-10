// джерело поточного часу. у тестах підміняємо на фіксований, щоб «сьогодні» не залежало від дня запуску
class Clock {
  const Clock();

  DateTime now() => DateTime.now();
}

class FixedClock implements Clock {
  FixedClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}
