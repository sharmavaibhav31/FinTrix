import 'dart:convert';

import 'package:expense_manager/core/data/legacy_migration.dart';
import 'package:expense_manager/core/data/legacy_migration_runner.dart';
import 'package:expense_manager/core/data/local_ledger_repository.dart';
import 'package:expense_manager/core/domain/ledger_entities.dart';
import 'package:expense_manager/core/domain/money.dart';
import 'package:expense_manager/core/settings/settings_store.dart';
import 'package:expense_manager/core/state/fintrix_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('LocalLedgerRepository & AccountBalanceCalculator (Prompt 2)', () {
    test('seeds Indian default categories and Cash + Bank accounts on first run',
        () async {
      final repo = LocalLedgerRepository.inMemory();
      await repo.initialize();

      final categories = await repo.getCategories();
      final accounts = await repo.getAccounts();

      expect(categories.length, greaterThanOrEqualTo(11));
      expect(categories.any((c) => c.name == 'Food'), isTrue);
      expect(categories.any((c) => c.name == 'Groceries'), isTrue);
      expect(accounts.any((a) => a.type == AccountType.cash), isTrue);
      expect(accounts.any((a) => a.type == AccountType.bank), isTrue);
    });

    test('runInTransaction rolls back all changes on error (NFR-05)', () async {
      final repo = LocalLedgerRepository.inMemory();
      await repo.initialize();

      await expectLater(
        () => repo.runInTransaction(() async {
          await repo.saveTransaction(
            LedgerTransaction(
              id: 'tx_1',
              type: TransactionType.expense,
              amount: const Money.fromRupees(500),
              timestamp: DateTime(2026, 11, 8),
              accountId: 'acc_bank_primary',
              categoryId: 'cat_food',
            ),
          );
          throw StateError('Simulated crash');
        }),
        throwsStateError,
      );

      final txns = await repo.getTransactions();
      expect(txns, isEmpty);
    });

    test('soft delete keeps item recoverable for 30 days and purges after 30 days',
        () async {
      final repo = LocalLedgerRepository.inMemory();
      await repo.initialize();

      final created = DateTime(2026, 11, 1);
      await repo.saveTransaction(
        LedgerTransaction(
          id: 'tx_del',
          type: TransactionType.expense,
          amount: const Money.fromRupees(250),
          timestamp: created,
          accountId: 'acc_cash',
          categoryId: 'cat_food',
        ),
      );

      await repo.softDeleteTransaction('tx_del', DateTime(2026, 11, 2));
      expect(await repo.getTransactions(), isEmpty);
      expect(await repo.getTransactions(includeDeleted: true), hasLength(1));

      await repo.restoreTransaction('tx_del');
      expect(await repo.getTransactions(), hasLength(1));

      await repo.softDeleteTransaction('tx_del', DateTime(2026, 11, 2));
      await repo.purgeExpiredDeleted(DateTime(2026, 12, 5));
      expect(await repo.getTransactions(includeDeleted: true), isEmpty);
    });

    test('reconciles account to both lower and higher balances (FR-ACC-04)',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final settings = await SettingsStore.load(prefs);
      final repo = LocalLedgerRepository.inMemory();
      await repo.initialize();

      final state = FintrixState(
        repository: repo,
        settingsStore: settings,
        nowProvider: () => DateTime(2026, 11, 8),
      );
      await state.load();

      final bank =
          state.accounts.firstWhere((a) => a.id == 'acc_bank_primary');
      await state.saveAccount(
        bank.copyWith(openingBalance: const Money.fromRupees(10000)),
      );
      expect(
        state.balanceForAccount(state.accountById('acc_bank_primary')!),
        const Money.fromRupees(10000),
      );

      // Reconcile to a LOWER balance (8,500 -> -1,500 adjustment)
      final lowerAdj = await state.reconcileAccount(
        state.accountById('acc_bank_primary')!,
        const Money.fromRupees(8500),
      );
      expect(lowerAdj, isNotNull);
      expect(lowerAdj!.amount, const Money.fromRupees(-1500));
      expect(
        state.balanceForAccount(state.accountById('acc_bank_primary')!),
        const Money.fromRupees(8500),
      );

      // Reconcile to a HIGHER balance (9,250 -> +750 adjustment)
      final higherAdj = await state.reconcileAccount(
        state.accountById('acc_bank_primary')!,
        const Money.fromRupees(9250),
      );
      expect(higherAdj, isNotNull);
      expect(higherAdj!.amount, const Money.fromRupees(750));
      expect(
        state.balanceForAccount(state.accountById('acc_bank_primary')!),
        const Money.fromRupees(9250),
      );
    });

    test('LegacyMigrationRunner migrates once, verifies totals, and marks done',
        () async {
      SharedPreferences.setMockInitialValues({
        LegacyPrefsKeys.expenses: jsonEncode([
          {
            'id': 'old_1',
            'title': 'Lunch',
            'amount': 125.50,
            'date': '2026-10-15T12:00:00.000',
            'category': 'food',
          },
          {
            'id': 'old_2',
            'title': 'Bus',
            'amount': 40.00,
            'date': '2026-10-16T09:00:00.000',
            'category': 'transportation',
          },
        ]),
        LegacyPrefsKeys.currencyCode: 'USD',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalLedgerRepository.inMemory();
      await repo.initialize();

      final result = await LegacyMigrationRunner.runIfNeeded(
        prefs: prefs,
        repository: repo,
      );

      expect(result, isNotNull);
      expect(result!.verified, isTrue);
      expect(result.expenses, hasLength(2));
      expect(prefs.getBool(LegacyPrefsKeys.migrationDone), isTrue);

      final stored = await repo.getTransactions();
      expect(stored, hasLength(2));

      // Second run is a no-op
      final second = await LegacyMigrationRunner.runIfNeeded(
        prefs: prefs,
        repository: repo,
      );
      expect(second, isNull);
    });
  });
}

