/// Pure Dart cycle date and Indian financial year calculations (FR-INC-02, FR-REP-05).
class BudgetCycle {
  final DateTime start; // Inclusive, at 00:00:00 local date
  final DateTime end; // Inclusive, at 23:59:59.999 local date

  const BudgetCycle({required this.start, required this.end});

  /// Returns the number of days in this cycle (inclusive).
  int get totalDays {
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    return e.difference(s).inDays + 1;
  }

  /// Returns days remaining from [reference] through [end], including today.
  /// Always returns at least 1 if [reference] is on or before [end].
  int daysLeftIncludingToday(DateTime reference) {
    final refDate = DateTime(reference.year, reference.month, reference.day);
    final endDate = DateTime(end.year, end.month, end.day);
    if (refDate.isAfter(endDate)) return 0;
    return endDate.difference(refDate).inDays + 1;
  }

  bool contains(DateTime timestamp) {
    return !timestamp.isBefore(start) && !timestamp.isAfter(end);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BudgetCycle && other.start == start && other.end == end);

  @override
  int get hashCode => Object.hash(start, end);
}

class CycleDateCalculator {
  const CycleDateCalculator._();

  /// Returns the number of days in [year]/[month], handling leap years.
  static int daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }

  /// Clamps a configured [payDay] (1..31) to the valid days in [year]/[month].
  static int clampedPayDay(int year, int month, int payDay) {
    if (payDay < 1) return 1;
    final maxDay = daysInMonth(year, month);
    return payDay > maxDay ? maxDay : payDay;
  }

  /// Computes the active [BudgetCycle] containing [reference] for a given
  /// [payDay] (1..31). Handles pay days 29..31 in short months and midnight
  /// boundaries on cycle start.
  static BudgetCycle cycleForDate(DateTime reference, {int payDay = 1}) {
    final localRef = DateTime(reference.year, reference.month, reference.day);
    final currentMonthStartDay =
        clampedPayDay(localRef.year, localRef.month, payDay);
    final currentMonthStart =
        DateTime(localRef.year, localRef.month, currentMonthStartDay);

    late final DateTime cycleStart;
    late final DateTime nextCycleStart;

    if (!localRef.isBefore(currentMonthStart)) {
      cycleStart = currentMonthStart;
      final nextMonth = localRef.month == 12 ? 1 : localRef.month + 1;
      final nextYear = localRef.month == 12 ? localRef.year + 1 : localRef.year;
      nextCycleStart = DateTime(
        nextYear,
        nextMonth,
        clampedPayDay(nextYear, nextMonth, payDay),
      );
    } else {
      final prevMonth = localRef.month == 1 ? 12 : localRef.month - 1;
      final prevYear = localRef.month == 1 ? localRef.year - 1 : localRef.year;
      cycleStart = DateTime(
        prevYear,
        prevMonth,
        clampedPayDay(prevYear, prevMonth, payDay),
      );
      nextCycleStart = currentMonthStart;
    }

    final endDay = nextCycleStart.subtract(const Duration(days: 1));
    final cycleEnd =
        DateTime(endDay.year, endDay.month, endDay.day, 23, 59, 59, 999);

    return BudgetCycle(start: cycleStart, end: cycleEnd);
  }

  /// Returns the Indian Financial Year (April 1 to March 31) for [date],
  /// e.g. FY 2026-27 for 2026-10-28, or FY 2025-26 for 2026-02-15.
  static ({int startYear, DateTime start, DateTime end, String label})
      indianFinancialYear(DateTime date) {
    final startYear = date.month >= 4 ? date.year : date.year - 1;
    final start = DateTime(startYear, 4, 1);
    final end = DateTime(startYear + 1, 3, 31, 23, 59, 59, 999);
    final shortEnd = ((startYear + 1) % 100).toString().padLeft(2, '0');
    return (
      startYear: startYear,
      start: start,
      end: end,
      label: 'FY $startYear-$shortEnd',
    );
  }
}

