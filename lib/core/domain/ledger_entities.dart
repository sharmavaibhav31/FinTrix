import 'money.dart';

/// Account types (FR-ACC-01).
enum AccountType {
  bank,
  cash,
  wallet,
  upiLite,
  creditCard,
  loan,
  investment,
}

class Account {
  final String id;
  final String name;
  final AccountType type;
  final Money openingBalance;
  final String? last4Digits; // FR-ACC-06: store only last 4 digits
  final bool isArchived;

  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.openingBalance,
    this.last4Digits,
    this.isArchived = false,
  });
}

/// Transaction types (FR-TXN-01).
enum TransactionType { expense, income, transfer, refund, adjustment }

enum TransactionStatus { posted, pendingReview, deleted }

enum CaptureSource { manual, widget, share, paste, statement, sms, notification }

class CategorySplit {
  final String categoryId;
  final Money amount;

  const CategorySplit({required this.categoryId, required this.amount});
}

class LedgerTransaction {
  final String id;
  final TransactionType type;
  final Money amount; // Always non-negative magnitude
  final DateTime timestamp;
  final String accountId;
  final String? destinationAccountId; // Used for transfers (FR-ACC-03)
  final String categoryId;
  final List<CategorySplit> splits; // FR-TXN-05
  final String? payee;
  final String? note;
  final List<String> tags;
  final String? method;
  final CaptureSource source;
  final String? referenceNumber;
  final TransactionStatus status;

  const LedgerTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.timestamp,
    required this.accountId,
    this.destinationAccountId,
    required this.categoryId,
    this.splits = const [],
    this.payee,
    this.note,
    this.tags = const [],
    this.method,
    this.source = CaptureSource.manual,
    this.referenceNumber,
    this.status = TransactionStatus.posted,
  });
}

/// Derives account balances from opening balance + posted ledger (FR-ACC-02, FR-ACC-03).
class AccountBalanceCalculator {
  const AccountBalanceCalculator._();

  static Money balanceForAccount(
    Account account,
    Iterable<LedgerTransaction> transactions,
  ) {
    var total = account.openingBalance;
    for (final txn in transactions) {
      if (txn.status != TransactionStatus.posted) continue;
      if (txn.accountId == account.id) {
        switch (txn.type) {
          case TransactionType.income:
          case TransactionType.refund:
            total += txn.amount;
          case TransactionType.expense:
          case TransactionType.transfer:
            total -= txn.amount;
          case TransactionType.adjustment:
            total += txn.amount;
        }
      } else if (txn.type == TransactionType.transfer &&
          txn.destinationAccountId == account.id) {
        total += txn.amount;
      }
    }
    return total;
  }
}

