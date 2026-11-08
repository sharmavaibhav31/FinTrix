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

  bool get isLiability =>
      type == AccountType.creditCard || type == AccountType.loan;

  bool get isSpendable =>
      !isArchived &&
      type != AccountType.loan &&
      type != AccountType.investment &&
      type != AccountType.creditCard;

  Account copyWith({
    String? id,
    String? name,
    AccountType? type,
    Money? openingBalance,
    String? last4Digits,
    bool? isArchived,
  }) {
    return Account(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      openingBalance: openingBalance ?? this.openingBalance,
      last4Digits: last4Digits ?? this.last4Digits,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}

class Category {
  final String id;
  final String name;
  final bool isDefault;
  final bool isIncome;
  final bool isArchived;

  const Category({
    required this.id,
    required this.name,
    this.isDefault = true,
    this.isIncome = false,
    this.isArchived = false,
  });

  Category copyWith({
    String? id,
    String? name,
    bool? isDefault,
    bool? isIncome,
    bool? isArchived,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      isDefault: isDefault ?? this.isDefault,
      isIncome: isIncome ?? this.isIncome,
      isArchived: isArchived ?? this.isArchived,
    );
  }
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
  /// Non-negative magnitude for standard types; signed for [TransactionType.adjustment]
  /// so reconciling to a lower balance subtracts cleanly (FR-ACC-04).
  final Money amount;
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
  final DateTime? deletedAt; // FR-TXN-04: soft delete, recoverable for 30 days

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
    this.deletedAt,
  });

  bool isRecoverableAt(DateTime now) {
    if (status != TransactionStatus.deleted || deletedAt == null) return false;
    return now.difference(deletedAt!).inDays <= 30;
  }

  LedgerTransaction copyWith({
    String? id,
    TransactionType? type,
    Money? amount,
    DateTime? timestamp,
    String? accountId,
    String? destinationAccountId,
    String? categoryId,
    List<CategorySplit>? splits,
    String? payee,
    String? note,
    List<String>? tags,
    String? method,
    CaptureSource? source,
    String? referenceNumber,
    TransactionStatus? status,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return LedgerTransaction(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      timestamp: timestamp ?? this.timestamp,
      accountId: accountId ?? this.accountId,
      destinationAccountId: destinationAccountId ?? this.destinationAccountId,
      categoryId: categoryId ?? this.categoryId,
      splits: splits ?? this.splits,
      payee: payee ?? this.payee,
      note: note ?? this.note,
      tags: tags ?? this.tags,
      method: method ?? this.method,
      source: source ?? this.source,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      status: status ?? this.status,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }
}

/// Derives account balances from opening balance + posted ledger (FR-ACC-02, FR-ACC-03, FR-ACC-04).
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

  /// Computes the signed adjustment [Money] needed to reconcile [account]
  /// from its derived balance to [realBalance] (FR-ACC-04).
  static Money reconcileDelta(
    Account account,
    Iterable<LedgerTransaction> transactions,
    Money realBalance,
  ) {
    final current = balanceForAccount(account, transactions);
    return realBalance - current;
  }
}
