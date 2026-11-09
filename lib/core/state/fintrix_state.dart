import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../features/capture/domain/dedupe_engine.dart';
import '../../features/capture/domain/upi_parser.dart';
import '../../features/plan/domain/safe_to_spend.dart';
import '../domain/cycle_date.dart';
import '../domain/ledger_entities.dart';
import '../domain/money.dart';
import '../domain/plan_entities.dart';
import '../domain/repositories.dart';
import '../settings/settings_store.dart';

class CaptureProcessOutcome {
  final ParseOutcome parseOutcome;
  final DedupeDecision? dedupeDecision;
  final CaptureEvent? event;
  final LedgerTransaction? autoPostedTransaction;

  const CaptureProcessOutcome({
    required this.parseOutcome,
    this.dedupeDecision,
    this.event,
    this.autoPostedTransaction,
  });
}

class NetWorthSummary {
  final Money totalAssets;
  final Money totalLiabilities;
  final Money netWorth;

  const NetWorthSummary({
    required this.totalAssets,
    required this.totalLiabilities,
    required this.netWorth,
  });
}

/// Central reactive state store for FinTrix 2.0.
class FintrixState extends ChangeNotifier {
  static const _uuid = Uuid();
  static const double autoPostConfidenceThreshold = 0.85;

  final LedgerRepository repository;
  final SettingsStore settingsStore;
  final DateTime Function() nowProvider;

  bool _loaded = false;
  List<Account> _accounts = [];
  List<Category> _categories = [];
  List<LedgerTransaction> _transactions = [];
  List<LedgerTransaction> _deletedTransactions = [];
  List<CategoryBudget> _budgets = [];
  List<RecurringBill> _bills = [];
  List<Pocket> _pockets = [];
  List<SavingsGoal> _goals = [];
  List<Holding> _holdings = [];
  List<CaptureEvent> _captureEvents = [];

  FintrixState({
    required this.repository,
    required this.settingsStore,
    DateTime Function()? nowProvider,
  }) : nowProvider = nowProvider ?? DateTime.now {
    settingsStore.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    settingsStore.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    notifyListeners();
  }

  bool get isLoaded => _loaded;
  DateTime get now => nowProvider();

  List<Account> get accounts => List.unmodifiable(_accounts);
  List<Account> get activeAccounts =>
      _accounts.where((a) => !a.isArchived).toList(growable: false);
  List<Category> get categories => List.unmodifiable(_categories);
  List<Category> get activeCategories =>
      _categories.where((c) => !c.isArchived).toList(growable: false);
  List<LedgerTransaction> get transactions => List.unmodifiable(_transactions);
  List<LedgerTransaction> get deletedTransactions =>
      List.unmodifiable(_deletedTransactions);
  List<CategoryBudget> get budgets => List.unmodifiable(_budgets);
  List<RecurringBill> get recurringBills => List.unmodifiable(_bills);
  List<Pocket> get pockets => List.unmodifiable(_pockets);
  List<SavingsGoal> get goals => List.unmodifiable(_goals);
  List<Holding> get holdings => List.unmodifiable(_holdings);
  List<CaptureEvent> get captureEvents => List.unmodifiable(_captureEvents);
  List<CaptureEvent> get pendingCaptureEvents => _captureEvents
      .where((e) => e.status == CaptureEventStatus.pendingReview)
      .toList(growable: false);

  BudgetCycle get currentCycle => CycleDateCalculator.cycleForDate(
        now,
        payDay: settingsStore.cycleStartDay,
      );

  BudgetCycle get previousCycle {
    final prevEnd = currentCycle.start.subtract(const Duration(days: 1));
    return CycleDateCalculator.cycleForDate(
      prevEnd,
      payDay: settingsStore.cycleStartDay,
    );
  }

  String cycleKeyFor(BudgetCycle cycle) =>
      '${cycle.start.year}-${cycle.start.month.toString().padLeft(2, '0')}-${cycle.start.day.toString().padLeft(2, '0')}';

  String get currentCycleKey => cycleKeyFor(currentCycle);

  Future<void> load() async {
    await repository.purgeExpiredDeleted(now);
    _accounts = await repository.getAccounts();
    _categories = await repository.getCategories();
    final allTxns = await repository.getTransactions(includeDeleted: true);
    _transactions = allTxns
        .where((t) => t.status != TransactionStatus.deleted)
        .toList(growable: false);
    _deletedTransactions = allTxns
        .where(
          (t) =>
              t.status == TransactionStatus.deleted && t.isRecoverableAt(now),
        )
        .toList(growable: false);
    _budgets = await repository.getBudgets();
    _bills = await repository.getRecurringBills();
    _pockets = await repository.getPockets();
    _goals = await repository.getGoals();
    _holdings = await repository.getHoldings();
    _captureEvents = await repository.getCaptureEvents();
    _loaded = true;
    notifyListeners();
  }

  Money balanceForAccount(Account account) {
    return AccountBalanceCalculator.balanceForAccount(account, _transactions);
  }

  Money get totalSpendableBalance {
    var sum = Money.zero;
    for (final acc in activeAccounts) {
      if (acc.isSpendable) {
        sum += balanceForAccount(acc);
      }
    }
    return sum;
  }

  List<RecurringBill> get unpaidBillsThisCycle {
    final key = currentCycleKey;
    return _bills.where((b) => !b.isPaidForCycle(key)).toList(growable: false);
  }

  Money get unpaidBillsTotalThisCycle {
    return unpaidBillsThisCycle.fold<Money>(
      Money.zero,
      (sum, b) => sum + b.amount,
    );
  }

  Money get remainingGoalContributionsThisCycle {
    return _goals.fold<Money>(
      Money.zero,
      (sum, g) => sum + g.requiredMonthlyAmount(now),
    );
  }

  Money get totalReservedPockets {
    return _pockets.fold<Money>(
      Money.zero,
      (sum, p) => sum + p.reservedAmount,
    );
  }

  SafeToSpendResult get safeToSpend {
    final daysLeft = currentCycle.daysLeftIncludingToday(now);
    return SafeToSpendCalculator.calculate(
      SafeToSpendInput(
        spendableBalance: totalSpendableBalance,
        unpaidBillsDueThisCycle: unpaidBillsTotalThisCycle,
        remainingGoalContributions: remainingGoalContributionsThisCycle,
        reservedPockets: totalReservedPockets,
        daysLeftIncludingToday: daysLeft <= 0 ? 1 : daysLeft,
      ),
    );
  }

  NetWorthSummary get netWorthSummary {
    var assets = Money.zero;
    var liabilities = Money.zero;

    for (final acc in activeAccounts) {
      final bal = balanceForAccount(acc);
      if (acc.isLiability) {
        liabilities += bal.abs();
      } else if (bal.isNegative) {
        liabilities += bal.abs();
      } else {
        assets += bal;
      }
    }

    for (final h in _holdings) {
      if (h.currentValue.isNegative) {
        liabilities += h.currentValue.abs();
      } else {
        assets += h.currentValue;
      }
    }

    return NetWorthSummary(
      totalAssets: assets,
      totalLiabilities: liabilities,
      netWorth: assets - liabilities,
    );
  }

  Category? categoryById(String id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  Account? accountById(String id) {
    for (final a in _accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  Future<LedgerTransaction> addTransaction({
    required TransactionType type,
    required Money amount,
    required DateTime timestamp,
    required String accountId,
    String? destinationAccountId,
    required String categoryId,
    String? payee,
    String? note,
    CaptureSource source = CaptureSource.manual,
    String? referenceNumber,
  }) async {
    final txn = LedgerTransaction(
      id: _uuid.v4(),
      type: type,
      amount: amount,
      timestamp: timestamp,
      accountId: accountId,
      destinationAccountId: destinationAccountId,
      categoryId: categoryId,
      payee: payee?.trim().isEmpty == true ? null : payee?.trim(),
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      source: source,
      referenceNumber: referenceNumber,
    );

    await repository.runInTransaction(() async {
      await repository.saveTransaction(txn);
      await _autoMatchRecurringBill(txn);
    });

    if (source == CaptureSource.manual) {
      await settingsStore.setLastUsedDefaults(
        categoryId: type == TransactionType.expense ? categoryId : null,
        accountId: accountId,
      );
    }

    await load();
    return txn;
  }

  Future<void> _autoMatchRecurringBill(LedgerTransaction txn) async {
    if (txn.type != TransactionType.expense) return;
    final cycle = CycleDateCalculator.cycleForDate(
      txn.timestamp,
      payDay: settingsStore.cycleStartDay,
    );
    final key = cycleKeyFor(cycle);
    for (final bill in _bills) {
      if (bill.isPaidForCycle(key)) continue;
      final sameCategory = bill.categoryId == txn.categoryId;
      final sameAmount = bill.amount == txn.amount;
      final nameMatch = txn.payee != null &&
          txn.payee!.toLowerCase().contains(bill.name.toLowerCase());
      if (sameAmount && (sameCategory || nameMatch)) {
        await repository.saveRecurringBill(bill.copyWith(paidCycleKey: key));
        break;
      }
    }
  }

  Future<void> updateTransaction(LedgerTransaction txn) async {
    await repository.runInTransaction(() async {
      await repository.saveTransaction(txn);
    });
    await load();
  }

  Future<void> softDeleteTransaction(String id) async {
    await repository.runInTransaction(() async {
      await repository.softDeleteTransaction(id, now);
    });
    await load();
  }

  Future<void> restoreTransaction(String id) async {
    await repository.runInTransaction(() async {
      await repository.restoreTransaction(id);
    });
    await load();
  }

  Future<void> saveAccount(Account account) async {
    await repository.runInTransaction(() async {
      await repository.saveAccount(account);
    });
    await load();
  }

  Future<LedgerTransaction?> reconcileAccount(
    Account account,
    Money realBalance,
  ) async {
    final delta = AccountBalanceCalculator.reconcileDelta(
      account,
      _transactions,
      realBalance,
    );
    if (delta.isZero) return null;
    return addTransaction(
      type: TransactionType.adjustment,
      amount: delta,
      timestamp: now,
      accountId: account.id,
      categoryId: 'cat_other',
      payee: 'Balance reconciliation',
      note: 'Reconciled to ${realBalance.formatIndian(showPaise: true)}',
    );
  }

  Future<void> saveBudget(CategoryBudget budget) async {
    await repository.runInTransaction(() async {
      await repository.saveBudget(budget);
    });
    await load();
  }

  Future<void> deleteBudget(String id) async {
    await repository.runInTransaction(() async {
      await repository.deleteBudget(id);
    });
    await load();
  }

  /// Returns newly triggered budget threshold alerts (80% and 100%, once each per cycle).
  Future<List<String>> evaluateBudgetAlerts() async {
    final cycle = currentCycle;
    final key = cycleKeyFor(cycle);
    final cycleTxns =
        _transactions.where((t) => cycle.contains(t.timestamp)).toList();
    final monthlyIncome = cycleTxns
        .where((t) => t.type == TransactionType.income)
        .fold<Money>(Money.zero, (s, t) => s + t.amount);

    final messages = <String>[];
    for (final budget in _budgets) {
      final limit = budget.effectiveLimit(monthlyIncome);
      if (!limit.isPositive) continue;
      final spent = cycleTxns
          .where((t) =>
              t.type == TransactionType.expense &&
              t.categoryId == budget.categoryId)
          .fold<Money>(Money.zero, (s, t) => s + t.amount);
      final pct = (spent.paise * 100) ~/ limit.paise;
      final catName = categoryById(budget.categoryId)?.name ?? 'Budget';

      final key100 = '${key}_${budget.id}_100';
      final key80 = '${key}_${budget.id}_80';
      if (pct >= 100 && !settingsStore.triggeredAlerts.contains(key100)) {
        await settingsStore.markAlertTriggered(key100);
        messages.add('$catName reached 100% of its cycle budget.');
      } else if (pct >= 80 && !settingsStore.triggeredAlerts.contains(key80)) {
        await settingsStore.markAlertTriggered(key80);
        messages.add('$catName reached $pct% of its cycle budget.');
      }
    }
    return messages;
  }

  Future<void> saveRecurringBill(RecurringBill bill) async {
    await repository.runInTransaction(() async {
      await repository.saveRecurringBill(bill);
    });
    await load();
  }

  Future<void> markBillPaid(RecurringBill bill) async {
    await repository.runInTransaction(() async {
      await repository.saveRecurringBill(
        bill.copyWith(paidCycleKey: currentCycleKey),
      );
    });
    await load();
  }

  Future<void> deleteRecurringBill(String id) async {
    await repository.runInTransaction(() async {
      await repository.deleteRecurringBill(id);
    });
    await load();
  }

  Future<void> savePocket(Pocket pocket) async {
    await repository.runInTransaction(() async {
      await repository.savePocket(pocket);
    });
    await load();
  }

  Future<void> deletePocket(String id) async {
    await repository.runInTransaction(() async {
      await repository.deletePocket(id);
    });
    await load();
  }

  Future<void> saveGoal(SavingsGoal goal) async {
    await repository.runInTransaction(() async {
      await repository.saveGoal(goal);
    });
    await load();
  }

  Future<void> deleteGoal(String id) async {
    await repository.runInTransaction(() async {
      await repository.deleteGoal(id);
    });
    await load();
  }

  Future<void> saveHolding(Holding holding) async {
    await repository.runInTransaction(() async {
      await repository.saveHolding(holding);
    });
    await load();
  }

  Future<void> deleteHolding(String id) async {
    await repository.runInTransaction(() async {
      await repository.deleteHolding(id);
    });
    await load();
  }

  /// Parses [rawText] with [UpiParser], runs [DedupeEngine] against existing
  /// transactions and capture events, and either auto-posts (high confidence)
  /// or queues for review (low confidence / ambiguous). Never stores OTPs or
  /// rejected messages (FR-CAP-01, FR-CAP-07, FR-CAP-08, FR-CAP-09, FR-CAP-10).
  Future<CaptureProcessOutcome> processCapturedText(
    String rawText, {
    required CaptureSource source,
    DateTime? receivedAt,
  }) async {
    final parseOutcome = UpiParser.parse(rawText, receivedAt: receivedAt ?? now);
    if (!parseOutcome.isMatched) {
      return CaptureProcessOutcome(parseOutcome: parseOutcome);
    }

    final candidate = parseOutcome.candidate!;
    final existingCandidates = <CaptureCandidate>[
      ..._captureEvents
          .where((e) => e.status != CaptureEventStatus.dismissed)
          .map((e) => e.toCandidate()),
      ..._transactions.map(
        (t) => CaptureCandidate(
          parserVersion: UpiParser.parserVersion,
          amount: t.amount.abs(),
          direction: t.type == TransactionType.income ||
                  t.type == TransactionType.refund
              ? CaptureDirection.credit
              : CaptureDirection.debit,
          accountTail: accountById(t.accountId)?.last4Digits,
          payee: t.payee,
          referenceNumber: t.referenceNumber,
          timestamp: t.timestamp,
          confidence: 1.0,
        ),
      ),
    ];

    final dedupe = DedupeEngine.evaluate(candidate, existingCandidates);
    if (dedupe.decision == DedupeDecision.duplicate) {
      return CaptureProcessOutcome(
        parseOutcome: parseOutcome,
        dedupeDecision: dedupe.decision,
      );
    }

    final accountId = _matchAccountId(candidate.accountTail);
    final dedupeKey = candidate.referenceNumber ??
        '${candidate.amount.paise}_${candidate.direction.name}_${candidate.accountTail ?? 'none'}_${candidate.timestamp.millisecondsSinceEpoch}';
    final storedRawText = settingsStore.keepRawCaptureText ? rawText : null;

    final shouldAutoPost = dedupe.decision == DedupeDecision.unique &&
        candidate.confidence >= autoPostConfidenceThreshold;

    if (shouldAutoPost) {
      final txn = LedgerTransaction(
        id: _uuid.v4(),
        type: candidate.direction == CaptureDirection.credit
            ? TransactionType.income
            : TransactionType.expense,
        amount: candidate.amount,
        timestamp: candidate.timestamp,
        accountId: accountId,
        categoryId: candidate.direction == CaptureDirection.credit
            ? 'cat_salary'
            : 'cat_other',
        payee: candidate.payee,
        source: source,
        referenceNumber: candidate.referenceNumber,
      );
      final event = CaptureEvent(
        id: _uuid.v4(),
        source: source,
        parserVersion: candidate.parserVersion,
        confidence: candidate.confidence,
        dedupeKey: dedupeKey,
        rawText: storedRawText,
        amount: candidate.amount,
        direction: candidate.direction,
        accountTail: candidate.accountTail,
        payee: candidate.payee,
        referenceNumber: candidate.referenceNumber,
        timestamp: candidate.timestamp,
        status: CaptureEventStatus.autoPosted,
        linkedTransactionId: txn.id,
      );
      await repository.runInTransaction(() async {
        await repository.saveTransaction(txn);
        await repository.saveCaptureEvent(event);
        await _autoMatchRecurringBill(txn);
      });
      await load();
      return CaptureProcessOutcome(
        parseOutcome: parseOutcome,
        dedupeDecision: dedupe.decision,
        event: event,
        autoPostedTransaction: txn,
      );
    } else {
      final reason = dedupe.decision == DedupeDecision.ambiguousReview
          ? 'Possible duplicate of an existing entry'
          : 'Low parser confidence (${(candidate.confidence * 100).round()}%)';
      final event = CaptureEvent(
        id: _uuid.v4(),
        source: source,
        parserVersion: candidate.parserVersion,
        confidence: candidate.confidence,
        dedupeKey: dedupeKey,
        rawText: storedRawText,
        amount: candidate.amount,
        direction: candidate.direction,
        accountTail: candidate.accountTail,
        payee: candidate.payee,
        referenceNumber: candidate.referenceNumber,
        timestamp: candidate.timestamp,
        status: CaptureEventStatus.pendingReview,
        reviewReason: reason,
      );
      await repository.runInTransaction(() async {
        await repository.saveCaptureEvent(event);
      });
      await load();
      return CaptureProcessOutcome(
        parseOutcome: parseOutcome,
        dedupeDecision: dedupe.decision,
        event: event,
      );
    }
  }

  Future<LedgerTransaction> confirmCaptureEvent(
    CaptureEvent event, {
    String? accountId,
    String? categoryId,
  }) async {
    final resolvedAccount = accountId ?? _matchAccountId(event.accountTail);
    final resolvedCategory = categoryId ??
        (event.direction == CaptureDirection.credit
            ? 'cat_salary'
            : 'cat_other');
    final txn = LedgerTransaction(
      id: _uuid.v4(),
      type: event.direction == CaptureDirection.credit
          ? TransactionType.income
          : TransactionType.expense,
      amount: event.amount,
      timestamp: event.timestamp,
      accountId: resolvedAccount,
      categoryId: resolvedCategory,
      payee: event.payee,
      source: event.source,
      referenceNumber: event.referenceNumber,
    );
    await repository.runInTransaction(() async {
      await repository.saveTransaction(txn);
      await repository.saveCaptureEvent(
        event.copyWith(
          status: CaptureEventStatus.confirmed,
          linkedTransactionId: txn.id,
        ),
      );
      await _autoMatchRecurringBill(txn);
    });
    await load();
    return txn;
  }

  Future<void> dismissCaptureEvent(CaptureEvent event) async {
    await repository.runInTransaction(() async {
      await repository.saveCaptureEvent(
        event.copyWith(status: CaptureEventStatus.dismissed),
      );
    });
    await load();
  }

  String _matchAccountId(String? tail) {
    if (tail != null && tail.isNotEmpty) {
      for (final acc in activeAccounts) {
        if (acc.last4Digits == tail) return acc.id;
      }
    }
    if (settingsStore.lastAccountId != null &&
        accountById(settingsStore.lastAccountId!) != null) {
      return settingsStore.lastAccountId!;
    }
    final bank = activeAccounts.where((a) => a.type == AccountType.bank);
    if (bank.isNotEmpty) return bank.first.id;
    return activeAccounts.isNotEmpty ? activeAccounts.first.id : 'acc_bank_primary';
  }
}

