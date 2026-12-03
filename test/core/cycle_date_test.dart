import 'package:expense_manager/core/domain/cycle_date.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CycleDateCalculator (FR-INC-02 & Section 5 date edge cases)', () {
    test('pay day 31 clamps cleanly in 30-day and February months', () {
      // Leap year Feb 2024 has 29 days
      final febLeap = CycleDateCalculator.cycleForDate(
        DateTime(2024, 2, 29, 10, 0),
        payDay: 31,
      );
      expect(febLeap.start, DateTime(2024, 2, 29));
      expect(febLeap.end.year, 2024);
      expect(febLeap.end.month, 3);
      expect(febLeap.end.day, 30);

      // Non-leap year Feb 2026 has 28 days
      final febNonLeap = CycleDateCalculator.cycleForDate(
        DateTime(2026, 2, 28, 0, 0),
        payDay: 31,
      );
      expect(febNonLeap.start, DateTime(2026, 2, 28));
      expect(febNonLeap.end.month, 3);
      expect(febNonLeap.end.day, 30);
    });

    test('midnight on cycle start belongs to new cycle', () {
      final cycle = CycleDateCalculator.cycleForDate(
        DateTime(2026, 10, 5, 0, 0, 0),
        payDay: 5,
      );
      expect(cycle.start, DateTime(2026, 10, 5));
      expect(cycle.contains(DateTime(2026, 10, 5, 0, 0, 0)), isTrue);
      expect(cycle.contains(DateTime(2026, 10, 4, 23, 59, 59)), isFalse);
    });

    test('daysLeftIncludingToday counts inclusive remaining days', () {
      final cycle = CycleDateCalculator.cycleForDate(
        DateTime(2026, 10, 31),
        payDay: 1,
      );
      expect(cycle.daysLeftIncludingToday(DateTime(2026, 10, 31)), 1);
      expect(cycle.daysLeftIncludingToday(DateTime(2026, 10, 1)), 31);
    });

    test('Indian financial year runs April 1 to March 31 (FR-REP-05)', () {
      final oct = CycleDateCalculator.indianFinancialYear(DateTime(2026, 10, 28));
      expect(oct.label, 'FY 2026-27');
      expect(oct.start, DateTime(2026, 4, 1));
      expect(oct.end.year, 2027);
      expect(oct.end.month, 3);
      expect(oct.end.day, 31);

      final feb = CycleDateCalculator.indianFinancialYear(DateTime(2026, 2, 15));
      expect(feb.label, 'FY 2025-26');
    });
  });
}

