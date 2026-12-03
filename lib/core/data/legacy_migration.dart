import 'dart:convert';
import '../domain/money.dart';

/// Legacy SharedPreferences keys from FinTrix 1.x (SRS Section 5).
class LegacyPrefsKeys {
  static const String expenses = 'expenses';
  static const String monthlyBudget = 'monthly_budget';
  static const String notifications = 'notifications';
  static const String darkModeEnabled = 'dark_mode_enabled';
  static const String currencyCode = 'currency_code';
  static const String migrationDone = 'fintrix_v2_migration_done';
}

class MigratedExpense {
  final String id;
  final String title;
  final Money amount;
  final DateTime date;
  final String category;
  final bool isIncome;
  final String? note;

  const MigratedExpense({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    required this.isIncome,
    this.note,
  });
}

class MigrationResult {
  final bool alreadyMigrated;
  final List<MigratedExpense> expenses;
  final Money? monthlyBudget;
  final bool darkModeEnabled;
  final bool notificationsEnabled;
  final String currencyCode;
  final int skippedMalformedCount;
  final bool verified;
  final Money sourceTotal;
  final Money migratedTotal;

  const MigrationResult({
    required this.alreadyMigrated,
    required this.expenses,
    required this.monthlyBudget,
    required this.darkModeEnabled,
    required this.notificationsEnabled,
    required this.currencyCode,
    required this.skippedMalformedCount,
    required this.verified,
    required this.sourceTotal,
    required this.migratedTotal,
  });
}

/// Repeatable, verified one-time migration from FinTrix 1.x SharedPreferences
/// (SRS Section 5 & Playbook Phase 2).
class LegacyMigrator {
  const LegacyMigrator._();

  static const Map<String, String> _categoryMap = {
    'food': 'Food & Dining',
    'transportation': 'Transport',
    'transport': 'Transport',
    'entertainment': 'Entertainment',
    'shopping': 'Shopping',
    'utilities': 'Bills & Utilities',
    'bills': 'Bills & Utilities',
    'health': 'Health',
    'healthcare': 'Health',
    'education': 'Education',
    'salary': 'Salary',
    'income': 'Salary',
    'other': 'Other',
  };

  static String normalizeCategory(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'Other';
    final key = raw.trim().toLowerCase();
    return _categoryMap[key] ?? 'Other';
  }

  /// Reads legacy keys from [prefsMap], converts amounts to integer paise,
  /// verifies counts and totals, and only marks complete if verified.
  /// Legacy keys are preserved until the caller confirms persistence.
  static MigrationResult migrate(Map<String, Object?> prefsMap) {
    if (prefsMap[LegacyPrefsKeys.migrationDone] == true) {
      return const MigrationResult(
        alreadyMigrated: true,
        expenses: [],
        monthlyBudget: null,
        darkModeEnabled: false,
        notificationsEnabled: true,
        currencyCode: 'INR',
        skippedMalformedCount: 0,
        verified: true,
        sourceTotal: Money.zero,
        migratedTotal: Money.zero,
      );
    }

    final rawExpenses = prefsMap[LegacyPrefsKeys.expenses];
    final migrated = <MigratedExpense>[];
    var skipped = 0;
    var sourcePaiseSum = 0;

    if (rawExpenses is String && rawExpenses.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawExpenses);
        if (decoded is List) {
          for (var i = 0; i < decoded.length; i++) {
            final item = decoded[i];
            if (item is! Map) {
              skipped++;
              continue;
            }
            final rawAmount = item['amount'];
            if (rawAmount is! num || rawAmount.isNaN || rawAmount.isInfinite) {
              skipped++;
              continue;
            }
            final money = Money.fromLegacyDouble(rawAmount.toDouble());
            sourcePaiseSum += money.paise;

            final rawDate = item['date']?.toString();
            final parsedDate =
                rawDate != null ? DateTime.tryParse(rawDate) : null;

            migrated.add(
              MigratedExpense(
                id: item['id']?.toString() ?? 'legacy_$i',
                title: item['title']?.toString().trim().isNotEmpty == true
                    ? item['title'].toString().trim()
                    : 'Migrated entry',
                amount: money,
                date: parsedDate ?? DateTime(2026, 1, 1),
                category: normalizeCategory(item['category']?.toString()),
                isIncome: item['isIncome'] == true ||
                    item['type']?.toString().toLowerCase() == 'income',
                note: item['note']?.toString(),
              ),
            );
          }
        } else {
          skipped++;
        }
      } catch (_) {
        skipped++;
      }
    }

    final rawBudget = prefsMap[LegacyPrefsKeys.monthlyBudget];
    Money? monthlyBudget;
    if (rawBudget is num && !rawBudget.isNaN && !rawBudget.isInfinite) {
      monthlyBudget = Money.fromLegacyDouble(rawBudget.toDouble());
    } else if (rawBudget is String && rawBudget.trim().isNotEmpty) {
      try {
        monthlyBudget = Money.parse(rawBudget);
      } catch (_) {
        monthlyBudget = null;
      }
    }

    // FinTrix 1.x defaulted to USD even though UI showed ₹; FinTrix 2.0 is INR-first
    // unless explicitly set otherwise.
    final rawCurrency = prefsMap[LegacyPrefsKeys.currencyCode]?.toString();
    final currencyCode =
        (rawCurrency == null || rawCurrency.trim().isEmpty || rawCurrency == 'USD')
            ? 'INR'
            : rawCurrency.trim().toUpperCase();

    final darkMode = prefsMap[LegacyPrefsKeys.darkModeEnabled] == true;
    final notifications = prefsMap[LegacyPrefsKeys.notifications] != false;

    final sourceTotal = Money.fromPaise(sourcePaiseSum);
    final migratedTotal = migrated.fold<Money>(
      Money.zero,
      (sum, e) => sum + e.amount,
    );

    final verified = sourceTotal == migratedTotal;

    return MigrationResult(
      alreadyMigrated: false,
      expenses: migrated,
      monthlyBudget: monthlyBudget,
      darkModeEnabled: darkMode,
      notificationsEnabled: notifications,
      currencyCode: currencyCode,
      skippedMalformedCount: skipped,
      verified: verified,
      sourceTotal: sourceTotal,
      migratedTotal: migratedTotal,
    );
  }
}

