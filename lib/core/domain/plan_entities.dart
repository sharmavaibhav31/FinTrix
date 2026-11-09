import 'ledger_entities.dart';
import 'money.dart';
import '../../features/capture/domain/upi_parser.dart';

/// Category budget (FR-BUD-01, FR-BUD-02, FR-BUD-03).
class CategoryBudget {
  final String id;
  final String categoryId;
  final Money? monthlyCap;
  final int? percentageOfIncome;
  final bool rollover;

  const CategoryBudget({
    required this.id,
    required this.categoryId,
    this.monthlyCap,
    this.percentageOfIncome,
    this.rollover = false,
  });

  Money effectiveLimit(Money monthlyIncome) {
    if (monthlyCap != null && monthlyCap!.isPositive) {
      return monthlyCap!;
    }
    if (percentageOfIncome != null &&
        percentageOfIncome! > 0 &&
        monthlyIncome.isPositive) {
      return Money.fromPaise((monthlyIncome.paise * percentageOfIncome!) ~/ 100);
    }
    return Money.zero;
  }

  CategoryBudget copyWith({
    String? id,
    String? categoryId,
    Money? monthlyCap,
    int? percentageOfIncome,
    bool? rollover,
  }) {
    return CategoryBudget(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      monthlyCap: monthlyCap ?? this.monthlyCap,
      percentageOfIncome: percentageOfIncome ?? this.percentageOfIncome,
      rollover: rollover ?? this.rollover,
    );
  }
}

/// Recurring bill / subscription (FR-BIL-01, FR-BIL-02).
class RecurringBill {
  final String id;
  final String name;
  final Money amount;
  final int dueDay;
  final String accountId;
  final String categoryId;
  final String? paidCycleKey;
  final bool reminderEnabled;

  const RecurringBill({
    required this.id,
    required this.name,
    required this.amount,
    required this.dueDay,
    required this.accountId,
    required this.categoryId,
    this.paidCycleKey,
    this.reminderEnabled = true,
  });

  bool isPaidForCycle(String cycleKey) => paidCycleKey == cycleKey;

  RecurringBill copyWith({
    String? id,
    String? name,
    Money? amount,
    int? dueDay,
    String? accountId,
    String? categoryId,
    String? paidCycleKey,
    bool clearPaidCycleKey = false,
    bool? reminderEnabled,
  }) {
    return RecurringBill(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      dueDay: dueDay ?? this.dueDay,
      accountId: accountId ?? this.accountId,
      categoryId: categoryId ?? this.categoryId,
      paidCycleKey:
          clearPaidCycleKey ? null : (paidCycleKey ?? this.paidCycleKey),
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    );
  }
}

/// Virtual earmark pocket with runway calculation (FR-BUD-06, FR-BUD-07).
class Pocket {
  final String id;
  final String name;
  final Money reservedAmount;
  final Money upfrontCosts;
  final Money monthlyDraw;
  final int targetMonths;

  const Pocket({
    required this.id,
    required this.name,
    required this.reservedAmount,
    this.upfrontCosts = Money.zero,
    required this.monthlyDraw,
    required this.targetMonths,
  });

  Pocket copyWith({
    String? id,
    String? name,
    Money? reservedAmount,
    Money? upfrontCosts,
    Money? monthlyDraw,
    int? targetMonths,
  }) {
    return Pocket(
      id: id ?? this.id,
      name: name ?? this.name,
      reservedAmount: reservedAmount ?? this.reservedAmount,
      upfrontCosts: upfrontCosts ?? this.upfrontCosts,
      monthlyDraw: monthlyDraw ?? this.monthlyDraw,
      targetMonths: targetMonths ?? this.targetMonths,
    );
  }
}

/// Savings goal with target date and monthly contribution (FR-SAV-01).
class SavingsGoal {
  final String id;
  final String name;
  final Money targetAmount;
  final Money currentAmount;
  final DateTime targetDate;
  final int priority;

  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.targetDate,
    this.priority = 1,
  });

  Money remainingAmount() => (targetAmount - currentAmount).clampZero();

  int monthsRemaining(DateTime now) {
    final months =
        (targetDate.year - now.year) * 12 + (targetDate.month - now.month);
    return months <= 0 ? 1 : months;
  }

  Money requiredMonthlyAmount(DateTime now) {
    final rem = remainingAmount();
    if (rem.isZero) return Money.zero;
    return rem.divideByDays(monthsRemaining(now));
  }

  SavingsGoal copyWith({
    String? id,
    String? name,
    Money? targetAmount,
    Money? currentAmount,
    DateTime? targetDate,
    int? priority,
  }) {
    return SavingsGoal(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      targetDate: targetDate ?? this.targetDate,
      priority: priority ?? this.priority,
    );
  }
}

enum HoldingType {
  fd,
  rd,
  ppf,
  epf,
  nps,
  mutualFund,
  stocks,
  gold,
  other,
}

/// Manual investment holding (FR-INV-01, FR-INV-03, FR-INV-04).
class Holding {
  final String id;
  final String name;
  final HoldingType type;
  final Money investedAmount;
  final Money currentValue;
  final DateTime asOfDate;

  const Holding({
    required this.id,
    required this.name,
    required this.type,
    required this.investedAmount,
    required this.currentValue,
    required this.asOfDate,
  });

  int ageInDays(DateTime now) {
    final diff = now.difference(asOfDate).inDays;
    return diff < 0 ? 0 : diff;
  }

  bool isStale(DateTime now, {int staleAfterDays = 30}) =>
      ageInDays(now) > staleAfterDays;

  Holding copyWith({
    String? id,
    String? name,
    HoldingType? type,
    Money? investedAmount,
    Money? currentValue,
    DateTime? asOfDate,
  }) {
    return Holding(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      investedAmount: investedAmount ?? this.investedAmount,
      currentValue: currentValue ?? this.currentValue,
      asOfDate: asOfDate ?? this.asOfDate,
    );
  }
}

enum CaptureEventStatus { pendingReview, autoPosted, confirmed, dismissed }

/// Separate capture audit event (SRS Section 6, FR-CAP-01..10).
class CaptureEvent {
  final String id;
  final CaptureSource source;
  final String parserVersion;
  final double confidence;
  final String dedupeKey;
  final String? rawText; // Stored only if user opts in (FR-CAP-10)
  final Money amount;
  final CaptureDirection direction;
  final String? accountTail;
  final String? payee;
  final String? referenceNumber;
  final DateTime timestamp;
  final CaptureEventStatus status;
  final String? linkedTransactionId;
  final String? reviewReason;

  const CaptureEvent({
    required this.id,
    required this.source,
    required this.parserVersion,
    required this.confidence,
    required this.dedupeKey,
    this.rawText,
    required this.amount,
    required this.direction,
    this.accountTail,
    this.payee,
    this.referenceNumber,
    required this.timestamp,
    required this.status,
    this.linkedTransactionId,
    this.reviewReason,
  });

  CaptureCandidate toCandidate() => CaptureCandidate(
        parserVersion: parserVersion,
        amount: amount,
        direction: direction,
        accountTail: accountTail,
        payee: payee,
        referenceNumber: referenceNumber,
        timestamp: timestamp,
        confidence: confidence,
      );

  CaptureEvent copyWith({
    CaptureEventStatus? status,
    String? linkedTransactionId,
    String? reviewReason,
  }) {
    return CaptureEvent(
      id: id,
      source: source,
      parserVersion: parserVersion,
      confidence: confidence,
      dedupeKey: dedupeKey,
      rawText: rawText,
      amount: amount,
      direction: direction,
      accountTail: accountTail,
      payee: payee,
      referenceNumber: referenceNumber,
      timestamp: timestamp,
      status: status ?? this.status,
      linkedTransactionId: linkedTransactionId ?? this.linkedTransactionId,
      reviewReason: reviewReason ?? this.reviewReason,
    );
  }
}

