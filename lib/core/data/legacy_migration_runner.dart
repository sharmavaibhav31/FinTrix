import 'package:shared_preferences/shared_preferences.dart';

import '../domain/ledger_entities.dart';
import '../domain/repositories.dart';
import 'legacy_migration.dart';

/// Runs [LegacyMigrator] once on startup if FinTrix 1.x SharedPreferences
/// keys exist, persists migrated entries transactionally, verifies counts and
/// totals, and marks migration complete only after verification succeeds.
class LegacyMigrationRunner {
  const LegacyMigrationRunner._();

  static Future<MigrationResult?> runIfNeeded({
    required SharedPreferences prefs,
    required LedgerRepository repository,
  }) async {
    if (prefs.getBool(LegacyPrefsKeys.migrationDone) == true) {
      return null;
    }

    final hasLegacyData = prefs.containsKey(LegacyPrefsKeys.expenses) ||
        prefs.containsKey(LegacyPrefsKeys.monthlyBudget) ||
        prefs.containsKey(LegacyPrefsKeys.darkModeEnabled) ||
        prefs.containsKey(LegacyPrefsKeys.currencyCode);

    if (!hasLegacyData) {
      return null;
    }

    final prefsMap = <String, Object?>{
      for (final key in prefs.getKeys()) key: prefs.get(key),
    };

    final result = LegacyMigrator.migrate(prefsMap);
    if (result.alreadyMigrated) return result;

    if (!result.verified) {
      return result;
    }

    final categories = await repository.getCategories();
    final accounts = await repository.getAccounts();
    final defaultAccountId =
        accounts.isNotEmpty ? accounts.first.id : 'acc_bank_primary';

    await repository.runInTransaction(() async {
      for (final item in result.expenses) {
        final catId = _matchCategoryId(item.category, categories);
        await repository.saveTransaction(
          LedgerTransaction(
            id: item.id,
            type: item.isIncome
                ? TransactionType.income
                : TransactionType.expense,
            amount: item.amount,
            timestamp: item.date,
            accountId: defaultAccountId,
            categoryId: catId,
            payee: item.title,
            note: item.note,
            source: CaptureSource.manual,
          ),
        );
      }
    });

    final stored = await repository.getTransactions();
    final migratedIds = result.expenses.map((e) => e.id).toSet();
    final storedMigrated =
        stored.where((t) => migratedIds.contains(t.id)).toList();

    if (storedMigrated.length == result.expenses.length) {
      await prefs.setBool(LegacyPrefsKeys.migrationDone, true);
    }

    return result;
  }

  static String _matchCategoryId(
    String normalizedName,
    List<Category> categories,
  ) {
    final lower = normalizedName.toLowerCase();
    for (final cat in categories) {
      final catLower = cat.name.toLowerCase();
      if (lower.contains(catLower) || catLower.contains(lower)) {
        return cat.id;
      }
    }
    return 'cat_other';
  }
}

