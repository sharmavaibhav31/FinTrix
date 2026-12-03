import 'package:expense_manager/core/domain/ledger_entities.dart';
import 'package:expense_manager/core/domain/money.dart';
import 'package:expense_manager/features/plan/domain/safe_to_spend.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SafeToSpendCalculator (FR-BUD-05)', () {
    test('calculates daily safe-to-spend with breakdown', () {
      final result = SafeToSpendCalculator.calculate(
        const SafeToSpendInput(
          spendableBalance: Money.fromRupees(45000),
          unpaidBillsDueThisCycle: Money.fromRupees(12000),
          remainingGoalContributions: Money.fromRupees(5000),
          reservedPockets: Money.fromRupees(8000),
          daysLeftIncludingToday: 10,
        ),
      );
      expect(result.rawRemaining, const Money.fromRupees(20000));
      expect(result.hasShortfall, isFalse);
      expect(result.shortfall, Money.zero);
      expect(result.dailySafeToSpend, const Money.fromRupees(2000));
    });

    test('clamps to zero and surfaces shortfall when negative', () {
      final result = SafeToSpendCalculator.calculate(
        const SafeToSpendInput(
          spendableBalance: Money.fromRupees(10000),
          unpaidBillsDueThisCycle: Money.fromRupees(12000),
          remainingGoalContributions: Money.fromRupees(3000),
          reservedPockets: Money.zero,
          daysLeftIncludingToday: 5,
        ),
      );
      expect(result.rawRemaining, const Money.fromRupees(-5000));
      expect(result.hasShortfall, isTrue);
      expect(result.shortfall, const Money.fromRupees(5000));
      expect(result.clampedRemaining, Money.zero);
      expect(result.dailySafeToSpend, Money.zero);
    });
  });

  group('RunwayCalculator (FR-BUD-07)', () {
    test('matches exact SRS worked example', () {
      // 60,000 bonus, 11,000 deposit, 12,000 monthly rent and charges, 6 months
      // = 49,000 available, 23,000 short, about 3,833 a month.
      final result = RunwayCalculator.calculate(
        const RunwayInput(
          pocketBalance: Money.fromRupees(60000),
          upfrontCosts: Money.fromRupees(11000),
          monthlyDraw: Money.fromRupees(12000),
          targetMonths: 6,
        ),
      );
      expect(result.availableAfterUpfront, const Money.fromRupees(49000));
      expect(result.totalNeededForTarget, const Money.fromRupees(72000));
      expect(result.shortfall, const Money.fromRupees(23000));
      expect(result.fullMonthsCovered, 4);
      // 2300000 paise ~/ 6 = 383333 paise = ₹3,833.33
      expect(result.monthlyTopUpNeeded, const Money.fromPaise(383333));
    });
  });

  group('AccountBalanceCalculator (FR-ACC-02 & FR-ACC-03)', () {
    test('derives balance and keeps self-transfers neutral across accounts', () {
      const bank = Account(
        id: 'bank1',
        name: 'HDFC',
        type: AccountType.bank,
        openingBalance: Money.fromRupees(10000),
        last4Digits: '4210',
      );
      const wallet = Account(
        id: 'wallet1',
        name: 'Cash',
        type: AccountType.cash,
        openingBalance: Money.fromRupees(500),
      );
      final txns = [
        LedgerTransaction(
          id: 't1',
          type: TransactionType.transfer,
          amount: const Money.fromRupees(2000),
          timestamp: DateTime(2026, 10, 30),
          accountId: 'bank1',
          destinationAccountId: 'wallet1',
          categoryId: 'transfer',
        ),
        LedgerTransaction(
          id: 't2',
          type: TransactionType.expense,
          amount: const Money.fromRupees(300),
          timestamp: DateTime(2026, 10, 30),
          accountId: 'wallet1',
          categoryId: 'food',
        ),
      ];

      final bankBal = AccountBalanceCalculator.balanceForAccount(bank, txns);
      final walletBal =
          AccountBalanceCalculator.balanceForAccount(wallet, txns);
      expect(bankBal, const Money.fromRupees(8000));
      expect(walletBal, const Money.fromRupees(2200));
      expect(bankBal + walletBal, const Money.fromRupees(10200));
    });
  });
}

