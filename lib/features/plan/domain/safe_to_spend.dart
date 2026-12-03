import '../../../core/domain/money.dart';

class SafeToSpendInput {
  final Money spendableBalance;
  final Money unpaidBillsDueThisCycle;
  final Money remainingGoalContributions;
  final Money reservedPockets;
  final int daysLeftIncludingToday;

  const SafeToSpendInput({
    required this.spendableBalance,
    required this.unpaidBillsDueThisCycle,
    required this.remainingGoalContributions,
    required this.reservedPockets,
    required this.daysLeftIncludingToday,
  });
}

class SafeToSpendResult {
  final Money rawRemaining;
  final Money clampedRemaining;
  final Money dailySafeToSpend;
  final bool hasShortfall;
  final Money shortfall;
  final SafeToSpendInput input;

  const SafeToSpendResult({
    required this.rawRemaining,
    required this.clampedRemaining,
    required this.dailySafeToSpend,
    required this.hasShortfall,
    required this.shortfall,
    required this.input,
  });
}

/// Pure Dart Safe-to-Spend calculator (FR-BUD-05).
/// Formula:
/// max(0, spendable balance - unpaid bills due this cycle
///        - remaining goal contributions - reserved pockets) / days left including today
class SafeToSpendCalculator {
  const SafeToSpendCalculator._();

  static SafeToSpendResult calculate(SafeToSpendInput input) {
    if (input.daysLeftIncludingToday <= 0) {
      throw ArgumentError.value(
        input.daysLeftIncludingToday,
        'daysLeftIncludingToday',
        'Must be >= 1',
      );
    }

    final raw = input.spendableBalance -
        input.unpaidBillsDueThisCycle -
        input.remainingGoalContributions -
        input.reservedPockets;

    final hasShortfall = raw.isNegative;
    final shortfall = hasShortfall ? raw.abs() : Money.zero;
    final clamped = raw.clampZero();
    final daily = clamped.divideByDays(input.daysLeftIncludingToday);

    return SafeToSpendResult(
      rawRemaining: raw,
      clampedRemaining: clamped,
      dailySafeToSpend: daily,
      hasShortfall: hasShortfall,
      shortfall: shortfall,
      input: input,
    );
  }
}

class RunwayInput {
  final Money pocketBalance;
  final Money upfrontCosts;
  final Money monthlyDraw;
  final int targetMonths;

  const RunwayInput({
    required this.pocketBalance,
    this.upfrontCosts = Money.zero,
    required this.monthlyDraw,
    required this.targetMonths,
  });
}

class RunwayResult {
  final Money availableAfterUpfront;
  final Money totalNeededForTarget;
  final Money shortfall;
  final Money monthlyTopUpNeeded;
  final int fullMonthsCovered;

  const RunwayResult({
    required this.availableAfterUpfront,
    required this.totalNeededForTarget,
    required this.shortfall,
    required this.monthlyTopUpNeeded,
    required this.fullMonthsCovered,
  });
}

/// Pure Dart pocket runway calculator (FR-BUD-07).
class RunwayCalculator {
  const RunwayCalculator._();

  static RunwayResult calculate(RunwayInput input) {
    if (input.targetMonths <= 0) {
      throw ArgumentError.value(
        input.targetMonths,
        'targetMonths',
        'Must be > 0',
      );
    }
    if (input.monthlyDraw.isNegative || input.monthlyDraw.isZero) {
      throw ArgumentError.value(
        input.monthlyDraw,
        'monthlyDraw',
        'Must be positive',
      );
    }

    final available = (input.pocketBalance - input.upfrontCosts).clampZero();
    final totalNeeded = Money.fromPaise(
      input.monthlyDraw.paise * input.targetMonths,
    );
    final rawDiff = totalNeeded - available;
    final shortfall = rawDiff.clampZero();
    final fullMonths = available.paise ~/ input.monthlyDraw.paise;
    final monthlyTopUp = shortfall.divideByDays(input.targetMonths);

    return RunwayResult(
      availableAfterUpfront: available,
      totalNeededForTarget: totalNeeded,
      shortfall: shortfall,
      monthlyTopUpNeeded: monthlyTopUp,
      fullMonthsCovered: fullMonths,
    );
  }
}

