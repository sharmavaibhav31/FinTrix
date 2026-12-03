import 'dart:convert';
import 'package:expense_manager/core/data/legacy_migration.dart';
import 'package:expense_manager/core/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LegacyMigrator (Section 5 Migration)', () {
    test('migrates valid expenses, normalizes categories, defaults USD -> INR', () {
      final prefs = <String, Object?>{
        LegacyPrefsKeys.expenses: jsonEncode([
          {
            'id': '1',
            'title': 'Metro',
            'amount': 45.5,
            'date': '2026-10-20T09:00:00',
            'category': 'transportation',
            'isIncome': false,
          },
          {
            'id': '2',
            'title': 'Dosa',
            'amount': 120.0,
            'date': '2026-10-21T13:00:00',
            'category': 'food',
            'isIncome': false,
          },
        ]),
        LegacyPrefsKeys.monthlyBudget: 15000.0,
        LegacyPrefsKeys.darkModeEnabled: true,
        LegacyPrefsKeys.notifications: true,
        LegacyPrefsKeys.currencyCode: 'USD',
      };

      final result = LegacyMigrator.migrate(prefs);
      expect(result.alreadyMigrated, isFalse);
      expect(result.verified, isTrue);
      expect(result.expenses.length, 2);
      expect(result.expenses[0].category, 'Transport');
      expect(result.expenses[1].category, 'Food & Dining');
      expect(result.migratedTotal, const Money.fromPaise(16550));
      expect(result.monthlyBudget, const Money.fromRupees(15000));
      expect(result.currencyCode, 'INR');
      expect(result.darkModeEnabled, isTrue);
    });

    test('handles empty or malformed JSON gracefully without crashing', () {
      final result = LegacyMigrator.migrate({
        LegacyPrefsKeys.expenses: '{not valid json',
        LegacyPrefsKeys.monthlyBudget: 'bad',
      });
      expect(result.expenses, isEmpty);
      expect(result.skippedMalformedCount, 1);
      expect(result.verified, isTrue);
      expect(result.monthlyBudget, isNull);
    });

    test('is idempotent once migrationDone flag is set', () {
      final result = LegacyMigrator.migrate({
        LegacyPrefsKeys.migrationDone: true,
        LegacyPrefsKeys.expenses: '[{"amount": 100}]',
      });
      expect(result.alreadyMigrated, isTrue);
      expect(result.expenses, isEmpty);
    });
  });
}

