import 'dart:convert';
import 'dart:io';

import '../../features/capture/domain/upi_parser.dart';
import '../domain/ledger_entities.dart';
import '../domain/money.dart';
import '../domain/plan_entities.dart';
import '../domain/repositories.dart';

/// Transactional local persistence adapter behind [LedgerRepository].
///
/// Uses atomic temp-file + rename for file-backed storage (NFR-05) and an
/// in-memory backing store for tests. Designed so Drift + SQLCipher (NFR-04)
/// can be swapped in without changing domain or presentation layers.
class LocalLedgerRepository implements LedgerRepository {
  @override
  final int schemaVersion = 1;

  final File? _storageFile;
  int _txDepth = 0;
  bool _dirty = false;

  final Map<String, Account> _accounts = {};
  final Map<String, Category> _categories = {};
  final Map<String, LedgerTransaction> _transactions = {};
  final Map<String, CategoryBudget> _budgets = {};
  final Map<String, RecurringBill> _bills = {};
  final Map<String, Pocket> _pockets = {};
  final Map<String, SavingsGoal> _goals = {};
  final Map<String, Holding> _holdings = {};
  final Map<String, CaptureEvent> _captureEvents = {};

  LocalLedgerRepository.inMemory() : _storageFile = null;

  LocalLedgerRepository.file(Directory directory, {String fileName = 'fintrix_ledger_v1.json'})
      : _storageFile = File('${directory.path}/$fileName');

  static const List<Category> defaultIndianCategories = [
    Category(id: 'cat_food', name: 'Food'),
    Category(id: 'cat_groceries', name: 'Groceries'),
    Category(id: 'cat_transport', name: 'Transport'),
    Category(id: 'cat_rent', name: 'Rent'),
    Category(id: 'cat_bills', name: 'Bills'),
    Category(id: 'cat_shopping', name: 'Shopping'),
    Category(id: 'cat_health', name: 'Health'),
    Category(id: 'cat_education', name: 'Education'),
    Category(id: 'cat_entertainment', name: 'Entertainment'),
    Category(id: 'cat_travel', name: 'Travel'),
    Category(id: 'cat_salary', name: 'Salary', isIncome: true),
    Category(id: 'cat_other', name: 'Other'),
  ];

  static const List<Account> defaultAccounts = [
    Account(
      id: 'acc_cash',
      name: 'Cash',
      type: AccountType.cash,
      openingBalance: Money.zero,
    ),
    Account(
      id: 'acc_bank_primary',
      name: 'Primary Bank',
      type: AccountType.bank,
      openingBalance: Money.zero,
    ),
  ];

  @override
  Future<void> initialize({bool seedDefaults = true}) async {
    if (_storageFile != null && await _storageFile.exists()) {
      final raw = await _storageFile.readAsString();
      if (raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _loadFromMap(decoded);
      }
    }

    if (seedDefaults) {
      var changed = false;
      if (_categories.isEmpty) {
        for (final cat in defaultIndianCategories) {
          _categories[cat.id] = cat;
        }
        changed = true;
      }
      if (_accounts.isEmpty) {
        for (final acc in defaultAccounts) {
          _accounts[acc.id] = acc;
        }
        changed = true;
      }
      if (changed) {
        await _persistNow();
      }
    }
  }

  @override
  Future<T> runInTransaction<T>(Future<T> Function() action) async {
    final snapshot = _serializeToMap();
    _txDepth++;
    try {
      final result = await action();
      _txDepth--;
      if (_txDepth == 0 && _dirty) {
        await _persistNow();
        _dirty = false;
      }
      return result;
    } catch (e) {
      _txDepth--;
      _loadFromMap(snapshot);
      _dirty = false;
      rethrow;
    }
  }

  Future<void> _markChanged() async {
    if (_txDepth > 0) {
      _dirty = true;
    } else {
      await _persistNow();
    }
  }

  Future<void> _persistNow() async {
    final file = _storageFile;
    if (file == null) return;
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(jsonEncode(_serializeToMap()), flush: true);
    await temp.rename(file.path);
  }

  @override
  Future<List<Account>> getAccounts() async => _accounts.values.toList();

  @override
  Future<void> saveAccount(Account account) async {
    _accounts[account.id] = account;
    await _markChanged();
  }

  @override
  Future<void> archiveAccount(String id) async {
    final existing = _accounts[id];
    if (existing == null) return;
    _accounts[id] = existing.copyWith(isArchived: true);
    await _markChanged();
  }

  @override
  Future<List<Category>> getCategories() async => _categories.values.toList();

  @override
  Future<void> saveCategory(Category category) async {
    _categories[category.id] = category;
    await _markChanged();
  }

  @override
  Future<List<LedgerTransaction>> getTransactions({
    bool includeDeleted = false,
  }) async {
    final list = _transactions.values.where(
      (t) => includeDeleted || t.status != TransactionStatus.deleted,
    ).toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  @override
  Future<void> saveTransaction(LedgerTransaction transaction) async {
    _transactions[transaction.id] = transaction;
    await _markChanged();
  }

  @override
  Future<void> softDeleteTransaction(String id, DateTime deletedAt) async {
    final existing = _transactions[id];
    if (existing == null) return;
    _transactions[id] = existing.copyWith(
      status: TransactionStatus.deleted,
      deletedAt: deletedAt,
    );
    await _markChanged();
  }

  @override
  Future<void> restoreTransaction(String id) async {
    final existing = _transactions[id];
    if (existing == null) return;
    _transactions[id] = existing.copyWith(
      status: TransactionStatus.posted,
      clearDeletedAt: true,
    );
    await _markChanged();
  }

  @override
  Future<void> purgeExpiredDeleted(DateTime now) async {
    final expiredIds = _transactions.values
        .where((t) =>
            t.status == TransactionStatus.deleted && !t.isRecoverableAt(now))
        .map((t) => t.id)
        .toList();
    if (expiredIds.isEmpty) return;
    for (final id in expiredIds) {
      _transactions.remove(id);
    }
    await _markChanged();
  }

  @override
  Future<List<CategoryBudget>> getBudgets() async => _budgets.values.toList();

  @override
  Future<void> saveBudget(CategoryBudget budget) async {
    _budgets[budget.id] = budget;
    await _markChanged();
  }

  @override
  Future<void> deleteBudget(String id) async {
    _budgets.remove(id);
    await _markChanged();
  }

  @override
  Future<List<RecurringBill>> getRecurringBills() async =>
      _bills.values.toList();

  @override
  Future<void> saveRecurringBill(RecurringBill bill) async {
    _bills[bill.id] = bill;
    await _markChanged();
  }

  @override
  Future<void> deleteRecurringBill(String id) async {
    _bills.remove(id);
    await _markChanged();
  }

  @override
  Future<List<Pocket>> getPockets() async => _pockets.values.toList();

  @override
  Future<void> savePocket(Pocket pocket) async {
    _pockets[pocket.id] = pocket;
    await _markChanged();
  }

  @override
  Future<void> deletePocket(String id) async {
    _pockets.remove(id);
    await _markChanged();
  }

  @override
  Future<List<SavingsGoal>> getGoals() async => _goals.values.toList();

  @override
  Future<void> saveGoal(SavingsGoal goal) async {
    _goals[goal.id] = goal;
    await _markChanged();
  }

  @override
  Future<void> deleteGoal(String id) async {
    _goals.remove(id);
    await _markChanged();
  }

  @override
  Future<List<Holding>> getHoldings() async => _holdings.values.toList();

  @override
  Future<void> saveHolding(Holding holding) async {
    _holdings[holding.id] = holding;
    await _markChanged();
  }

  @override
  Future<void> deleteHolding(String id) async {
    _holdings.remove(id);
    await _markChanged();
  }

  @override
  Future<List<CaptureEvent>> getCaptureEvents() async {
    final list = _captureEvents.values.toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  @override
  Future<void> saveCaptureEvent(CaptureEvent event) async {
    _captureEvents[event.id] = event;
    await _markChanged();
  }

  @override
  Future<void> clearAllData() async {
    _accounts.clear();
    _categories.clear();
    _transactions.clear();
    _budgets.clear();
    _bills.clear();
    _pockets.clear();
    _goals.clear();
    _holdings.clear();
    _captureEvents.clear();
    await initialize(seedDefaults: true);
  }

  Map<String, dynamic> _serializeToMap() {
    return {
      'schemaVersion': schemaVersion,
      'accounts': _accounts.values.map(_accountToJson).toList(),
      'categories': _categories.values.map(_categoryToJson).toList(),
      'transactions': _transactions.values.map(_txnToJson).toList(),
      'budgets': _budgets.values.map(_budgetToJson).toList(),
      'bills': _bills.values.map(_billToJson).toList(),
      'pockets': _pockets.values.map(_pocketToJson).toList(),
      'goals': _goals.values.map(_goalToJson).toList(),
      'holdings': _holdings.values.map(_holdingToJson).toList(),
      'captureEvents': _captureEvents.values.map(_captureToJson).toList(),
    };
  }

  void _loadFromMap(Map<String, dynamic> map) {
    _accounts.clear();
    _categories.clear();
    _transactions.clear();
    _budgets.clear();
    _bills.clear();
    _pockets.clear();
    _goals.clear();
    _holdings.clear();
    _captureEvents.clear();

    for (final raw in (map['accounts'] as List? ?? const [])) {
      final a = _accountFromJson(raw as Map<String, dynamic>);
      _accounts[a.id] = a;
    }
    for (final raw in (map['categories'] as List? ?? const [])) {
      final c = _categoryFromJson(raw as Map<String, dynamic>);
      _categories[c.id] = c;
    }
    for (final raw in (map['transactions'] as List? ?? const [])) {
      final t = _txnFromJson(raw as Map<String, dynamic>);
      _transactions[t.id] = t;
    }
    for (final raw in (map['budgets'] as List? ?? const [])) {
      final b = _budgetFromJson(raw as Map<String, dynamic>);
      _budgets[b.id] = b;
    }
    for (final raw in (map['bills'] as List? ?? const [])) {
      final b = _billFromJson(raw as Map<String, dynamic>);
      _bills[b.id] = b;
    }
    for (final raw in (map['pockets'] as List? ?? const [])) {
      final p = _pocketFromJson(raw as Map<String, dynamic>);
      _pockets[p.id] = p;
    }
    for (final raw in (map['goals'] as List? ?? const [])) {
      final g = _goalFromJson(raw as Map<String, dynamic>);
      _goals[g.id] = g;
    }
    for (final raw in (map['holdings'] as List? ?? const [])) {
      final h = _holdingFromJson(raw as Map<String, dynamic>);
      _holdings[h.id] = h;
    }
    for (final raw in (map['captureEvents'] as List? ?? const [])) {
      final e = _captureFromJson(raw as Map<String, dynamic>);
      _captureEvents[e.id] = e;
    }
  }

  static Map<String, dynamic> _accountToJson(Account a) => {
        'id': a.id,
        'name': a.name,
        'type': a.type.name,
        'openingBalancePaise': a.openingBalance.paise,
        'last4Digits': a.last4Digits,
        'isArchived': a.isArchived,
      };

  static Account _accountFromJson(Map<String, dynamic> m) => Account(
        id: m['id'] as String,
        name: m['name'] as String,
        type: AccountType.values.byName(m['type'] as String),
        openingBalance: Money.fromPaise(m['openingBalancePaise'] as int),
        last4Digits: m['last4Digits'] as String?,
        isArchived: m['isArchived'] as bool? ?? false,
      );

  static Map<String, dynamic> _categoryToJson(Category c) => {
        'id': c.id,
        'name': c.name,
        'isDefault': c.isDefault,
        'isIncome': c.isIncome,
        'isArchived': c.isArchived,
      };

  static Category _categoryFromJson(Map<String, dynamic> m) => Category(
        id: m['id'] as String,
        name: m['name'] as String,
        isDefault: m['isDefault'] as bool? ?? true,
        isIncome: m['isIncome'] as bool? ?? false,
        isArchived: m['isArchived'] as bool? ?? false,
      );

  static Map<String, dynamic> _txnToJson(LedgerTransaction t) => {
        'id': t.id,
        'type': t.type.name,
        'amountPaise': t.amount.paise,
        'timestamp': t.timestamp.toIso8601String(),
        'accountId': t.accountId,
        'destinationAccountId': t.destinationAccountId,
        'categoryId': t.categoryId,
        'splits': t.splits
            .map((s) => {'categoryId': s.categoryId, 'paise': s.amount.paise})
            .toList(),
        'payee': t.payee,
        'note': t.note,
        'tags': t.tags,
        'method': t.method,
        'source': t.source.name,
        'referenceNumber': t.referenceNumber,
        'status': t.status.name,
        'deletedAt': t.deletedAt?.toIso8601String(),
      };

  static LedgerTransaction _txnFromJson(Map<String, dynamic> m) =>
      LedgerTransaction(
        id: m['id'] as String,
        type: TransactionType.values.byName(m['type'] as String),
        amount: Money.fromPaise(m['amountPaise'] as int),
        timestamp: DateTime.parse(m['timestamp'] as String),
        accountId: m['accountId'] as String,
        destinationAccountId: m['destinationAccountId'] as String?,
        categoryId: m['categoryId'] as String,
        splits: (m['splits'] as List? ?? const [])
            .map((s) => CategorySplit(
                  categoryId: (s as Map<String, dynamic>)['categoryId'] as String,
                  amount: Money.fromPaise(s['paise'] as int),
                ))
            .toList(),
        payee: m['payee'] as String?,
        note: m['note'] as String?,
        tags: (m['tags'] as List? ?? const []).cast<String>(),
        method: m['method'] as String?,
        source: CaptureSource.values.byName(m['source'] as String),
        referenceNumber: m['referenceNumber'] as String?,
        status: TransactionStatus.values.byName(m['status'] as String),
        deletedAt: m['deletedAt'] != null
            ? DateTime.parse(m['deletedAt'] as String)
            : null,
      );

  static Map<String, dynamic> _budgetToJson(CategoryBudget b) => {
        'id': b.id,
        'categoryId': b.categoryId,
        'monthlyCapPaise': b.monthlyCap?.paise,
        'percentageOfIncome': b.percentageOfIncome,
        'rollover': b.rollover,
      };

  static CategoryBudget _budgetFromJson(Map<String, dynamic> m) =>
      CategoryBudget(
        id: m['id'] as String,
        categoryId: m['categoryId'] as String,
        monthlyCap: m['monthlyCapPaise'] != null
            ? Money.fromPaise(m['monthlyCapPaise'] as int)
            : null,
        percentageOfIncome: m['percentageOfIncome'] as int?,
        rollover: m['rollover'] as bool? ?? false,
      );

  static Map<String, dynamic> _billToJson(RecurringBill b) => {
        'id': b.id,
        'name': b.name,
        'amountPaise': b.amount.paise,
        'dueDay': b.dueDay,
        'accountId': b.accountId,
        'categoryId': b.categoryId,
        'paidCycleKey': b.paidCycleKey,
        'reminderEnabled': b.reminderEnabled,
      };

  static RecurringBill _billFromJson(Map<String, dynamic> m) => RecurringBill(
        id: m['id'] as String,
        name: m['name'] as String,
        amount: Money.fromPaise(m['amountPaise'] as int),
        dueDay: m['dueDay'] as int,
        accountId: m['accountId'] as String,
        categoryId: m['categoryId'] as String,
        paidCycleKey: m['paidCycleKey'] as String?,
        reminderEnabled: m['reminderEnabled'] as bool? ?? true,
      );

  static Map<String, dynamic> _pocketToJson(Pocket p) => {
        'id': p.id,
        'name': p.name,
        'reservedPaise': p.reservedAmount.paise,
        'upfrontPaise': p.upfrontCosts.paise,
        'monthlyDrawPaise': p.monthlyDraw.paise,
        'targetMonths': p.targetMonths,
      };

  static Pocket _pocketFromJson(Map<String, dynamic> m) => Pocket(
        id: m['id'] as String,
        name: m['name'] as String,
        reservedAmount: Money.fromPaise(m['reservedPaise'] as int),
        upfrontCosts: Money.fromPaise(m['upfrontPaise'] as int? ?? 0),
        monthlyDraw: Money.fromPaise(m['monthlyDrawPaise'] as int),
        targetMonths: m['targetMonths'] as int,
      );

  static Map<String, dynamic> _goalToJson(SavingsGoal g) => {
        'id': g.id,
        'name': g.name,
        'targetPaise': g.targetAmount.paise,
        'currentPaise': g.currentAmount.paise,
        'targetDate': g.targetDate.toIso8601String(),
        'priority': g.priority,
      };

  static SavingsGoal _goalFromJson(Map<String, dynamic> m) => SavingsGoal(
        id: m['id'] as String,
        name: m['name'] as String,
        targetAmount: Money.fromPaise(m['targetPaise'] as int),
        currentAmount: Money.fromPaise(m['currentPaise'] as int),
        targetDate: DateTime.parse(m['targetDate'] as String),
        priority: m['priority'] as int? ?? 1,
      );

  static Map<String, dynamic> _holdingToJson(Holding h) => {
        'id': h.id,
        'name': h.name,
        'type': h.type.name,
        'investedPaise': h.investedAmount.paise,
        'currentPaise': h.currentValue.paise,
        'asOfDate': h.asOfDate.toIso8601String(),
      };

  static Holding _holdingFromJson(Map<String, dynamic> m) => Holding(
        id: m['id'] as String,
        name: m['name'] as String,
        type: HoldingType.values.byName(m['type'] as String),
        investedAmount: Money.fromPaise(m['investedPaise'] as int),
        currentValue: Money.fromPaise(m['currentPaise'] as int),
        asOfDate: DateTime.parse(m['asOfDate'] as String),
      );

  static Map<String, dynamic> _captureToJson(CaptureEvent e) => {
        'id': e.id,
        'source': e.source.name,
        'parserVersion': e.parserVersion,
        'confidence': e.confidence,
        'dedupeKey': e.dedupeKey,
        'rawText': e.rawText,
        'amountPaise': e.amount.paise,
        'direction': e.direction.name,
        'accountTail': e.accountTail,
        'payee': e.payee,
        'referenceNumber': e.referenceNumber,
        'timestamp': e.timestamp.toIso8601String(),
        'status': e.status.name,
        'linkedTransactionId': e.linkedTransactionId,
        'reviewReason': e.reviewReason,
      };

  static CaptureEvent _captureFromJson(Map<String, dynamic> m) => CaptureEvent(
        id: m['id'] as String,
        source: CaptureSource.values.byName(m['source'] as String),
        parserVersion: m['parserVersion'] as String,
        confidence: (m['confidence'] as num).toDouble(),
        dedupeKey: m['dedupeKey'] as String,
        rawText: m['rawText'] as String?,
        amount: Money.fromPaise(m['amountPaise'] as int),
        direction: CaptureDirection.values.byName(m['direction'] as String),
        accountTail: m['accountTail'] as String?,
        payee: m['payee'] as String?,
        referenceNumber: m['referenceNumber'] as String?,
        timestamp: DateTime.parse(m['timestamp'] as String),
        status: CaptureEventStatus.values.byName(m['status'] as String),
        linkedTransactionId: m['linkedTransactionId'] as String?,
        reviewReason: m['reviewReason'] as String?,
      );
}

