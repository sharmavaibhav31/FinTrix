import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/domain/ledger_entities.dart';
import '../../../core/domain/money.dart';
import '../../../core/domain/plan_entities.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/state/fintrix_state.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/fintrix_components.dart';

/// Plan tab: Cycle summary, daily spending CustomPaint chart, category budgets,
/// and recurring bills (FR-BUD-01..03, FR-BIL-01..02, FR-REP-01..02).
class PlanScreen extends StatelessWidget {
  static const _uuid = Uuid();
  final FintrixState state;

  const PlanScreen({super.key, required this.state});

  void _showAddBudgetDialog(BuildContext context) {
    final categories =
        state.activeCategories.where((c) => !c.isIncome).toList();
    if (categories.isEmpty) return;

    var selectedCatId = categories.first.id;
    var byPercentage = false;
    final valueController = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add category budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedCatId,
                decoration: const InputDecoration(
                  labelText: AppStrings.categoryLabel,
                ),
                items: categories
                    .map(
                      (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedCatId = v);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Monthly cap')),
                  ButtonSegment(value: true, label: Text('% of income')),
                ],
                selected: {byPercentage},
                onSelectionChanged: (s) =>
                    setDialogState(() => byPercentage = s.first),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: valueController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: byPercentage ? 'Percentage (1-100)' : 'Cap amount',
                  prefixText: byPercentage ? null : '₹ ',
                  suffixText: byPercentage ? '%' : null,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(AppStrings.cancel),
            ),
            FilledButton(
              onPressed: () async {
                final raw = valueController.text.trim();
                if (raw.isEmpty) return;
                if (byPercentage) {
                  final pct = int.tryParse(raw);
                  if (pct == null || pct <= 0 || pct > 100) return;
                  await state.saveBudget(
                    CategoryBudget(
                      id: _uuid.v4(),
                      categoryId: selectedCatId,
                      percentageOfIncome: pct,
                    ),
                  );
                } else {
                  try {
                    final cap = Money.parse(raw);
                    if (!cap.isPositive) return;
                    await state.saveBudget(
                      CategoryBudget(
                        id: _uuid.v4(),
                        categoryId: selectedCatId,
                        monthlyCap: cap,
                      ),
                    );
                  } catch (_) {
                    return;
                  }
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text(AppStrings.save),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddBillDialog(BuildContext context) {
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    var dueDay = 5;
    var reminderEnabled = true;
    final accounts = state.activeAccounts;
    final categories =
        state.activeCategories.where((c) => !c.isIncome).toList();
    var accountId =
        accounts.isNotEmpty ? accounts.first.id : 'acc_bank_primary';
    var categoryId = categories.any((c) => c.id == 'cat_bills')
        ? 'cat_bills'
        : (categories.isNotEmpty ? categories.first.id : 'cat_other');

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add recurring bill'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Bill name'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<int>(
                  initialValue: dueDay,
                  decoration: const InputDecoration(labelText: 'Due day'),
                  items: List.generate(
                    31,
                    (i) => DropdownMenuItem(
                      value: i + 1,
                      child: Text('Day ${i + 1}'),
                    ),
                  ),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => dueDay = v);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  initialValue: categoryId,
                  decoration: const InputDecoration(
                    labelText: AppStrings.categoryLabel,
                  ),
                  items: categories
                      .map(
                        (c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => categoryId = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Reminder enabled'),
                  value: reminderEnabled,
                  onChanged: (v) => setDialogState(() => reminderEnabled = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(AppStrings.cancel),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                try {
                  final amt = Money.parse(amountController.text);
                  if (!amt.isPositive) return;
                  await state.saveRecurringBill(
                    RecurringBill(
                      id: _uuid.v4(),
                      name: name,
                      amount: amt,
                      dueDay: dueDay,
                      accountId: accountId,
                      categoryId: categoryId,
                      reminderEnabled: reminderEnabled,
                    ),
                  );
                } catch (_) {
                  return;
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text(AppStrings.save),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final hideAmounts = state.settingsStore.hideAmounts;
        final cycle = state.currentCycle;
        final prevCycle = state.previousCycle;
        final cycleTxns =
            state.transactions.where((t) => cycle.contains(t.timestamp)).toList();
        final prevTxns = state.transactions
            .where((t) => prevCycle.contains(t.timestamp))
            .toList();

        final income = cycleTxns
            .where((t) => t.type == TransactionType.income)
            .fold<Money>(Money.zero, (s, t) => s + t.amount);
        final spend = cycleTxns
            .where((t) => t.type == TransactionType.expense)
            .fold<Money>(Money.zero, (s, t) => s + t.amount);
        final prevSpend = prevTxns
            .where((t) => t.type == TransactionType.expense)
            .fold<Money>(Money.zero, (s, t) => s + t.amount);
        final saved = income - spend;
        final savingsRate = income.isPositive
            ? ((saved.paise * 100) ~/ income.paise).clamp(-999, 100)
            : 0;

        // Top categories
        final spendByCat = <String, Money>{};
        for (final t in cycleTxns.where((t) => t.type == TransactionType.expense)) {
          spendByCat[t.categoryId] =
              (spendByCat[t.categoryId] ?? Money.zero) + t.amount;
        }
        final topCats = spendByCat.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        // Daily spending series for cycle
        final totalDays = cycle.totalDays;
        final dailySpendPaise = List<int>.filled(totalDays, 0);
        for (final t in cycleTxns.where((t) => t.type == TransactionType.expense)) {
          final dayIndex = DateTime(
            t.timestamp.year,
            t.timestamp.month,
            t.timestamp.day,
          ).difference(DateTime(cycle.start.year, cycle.start.month, cycle.start.day)).inDays;
          if (dayIndex >= 0 && dayIndex < totalDays) {
            dailySpendPaise[dayIndex] += t.amount.paise;
          }
        }

        final hasEnoughDataForInsights =
            cycleTxns.length >= 5 && prevTxns.isNotEmpty;

        return Scaffold(
          appBar: AppBar(
            title: const Text(AppStrings.navPlan),
            backgroundColor: tokens.background,
            foregroundColor: tokens.text,
            elevation: 0,
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              // Cycle Summary
              FintrixCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cycle summary (${DateFormat('d MMM').format(cycle.start)} – ${DateFormat('d MMM').format(cycle.end)})',
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _SummaryRow(
                      label: 'Income',
                      amount: income,
                      hideAmounts: hideAmounts,
                    ),
                    _SummaryRow(
                      label: 'Spend',
                      amount: -spend,
                      hideAmounts: hideAmounts,
                    ),
                    _SummaryRow(
                      label: 'Saved ($savingsRate%)',
                      amount: saved,
                      hideAmounts: hideAmounts,
                    ),
                    if (prevSpend.isPositive) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Previous cycle spend: ${hideAmounts ? '₹••••' : prevSpend.formatIndian()}',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Daily spending CustomPaint line chart
              FintrixCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Daily spending', style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Semantics(
                      label:
                          'Daily spending chart for $totalDays days. Total spent ${spend.formatIndian()}.',
                      child: SizedBox(
                        height: 120,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _DailySpendChartPainter(
                            dailyPaise: dailySpendPaise,
                            lineColor: tokens.accent,
                            gridColor: tokens.hairline,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      cycleTxns.isEmpty
                          ? 'No expenses recorded in this cycle yet.'
                          : 'Total cycle spend: ${hideAmounts ? '₹••••' : spend.formatIndian()} across $totalDays days',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),

              if (topCats.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                FintrixCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Top categories', style: textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.sm),
                      ...topCats.take(5).map((entry) {
                        final catName =
                            state.categoryById(entry.key)?.name ?? 'Other';
                        final fraction = spend.isPositive
                            ? (entry.value.paise / spend.paise).clamp(0.0, 1.0)
                            : 0.0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(catName, style: textTheme.bodyLarge),
                                  FintrixAmountText(
                                    amount: entry.value,
                                    hideAmounts: hideAmounts,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              LinearProgressIndicator(
                                value: fraction,
                                backgroundColor: tokens.hairline,
                                color: tokens.accent,
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],

              // Insights (FR-REP-02: show none when data is thin)
              if (hasEnoughDataForInsights) ...[
                const SizedBox(height: AppSpacing.md),
                FintrixCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Cycle insight', style: textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        spend > prevSpend
                            ? 'Spending is ${(spend - prevSpend).formatIndian()} higher than your previous cycle.'
                            : 'Spending is ${(prevSpend - spend).formatIndian()} lower than your previous cycle.',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],

              // Category budgets
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Category budgets', style: textTheme.titleMedium),
                  TextButton.icon(
                    onPressed: () => _showAddBudgetDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add budget'),
                  ),
                ],
              ),
              if (state.budgets.isEmpty)
                const EmptyStateView(
                  icon: Icons.pie_chart_outline,
                  title: 'No category budgets',
                  body: 'Set a monthly cap or percentage to get 80% and 100% alerts.',
                )
              else
                ...state.budgets.map((budget) {
                  final catName =
                      state.categoryById(budget.categoryId)?.name ?? 'Other';
                  final limit = budget.effectiveLimit(income);
                  final spent = spendByCat[budget.categoryId] ?? Money.zero;
                  final pct = limit.isPositive
                      ? ((spent.paise * 100) ~/ limit.paise)
                      : 0;
                  final statusLabel = pct >= 100
                      ? 'Limit reached ($pct%)'
                      : (pct >= 80 ? 'Near limit ($pct%)' : '$pct% used');

                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: FintrixCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(catName, style: textTheme.titleMedium),
                              IconButton(
                                tooltip: AppStrings.delete,
                                onPressed: () => state.deleteBudget(budget.id),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(statusLabel, style: textTheme.bodyMedium),
                              Text(
                                '${hideAmounts ? '₹••••' : spent.formatIndian()} / ${hideAmounts ? '₹••••' : limit.formatIndian()}',
                                style: textTheme.labelLarge,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          LinearProgressIndicator(
                            value: (pct / 100).clamp(0.0, 1.0),
                            backgroundColor: tokens.hairline,
                            color: pct >= 100 ? tokens.negative : tokens.accent,
                          ),
                        ],
                      ),
                    ),
                  );
                }),

              // Recurring bills
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Recurring bills', style: textTheme.titleMedium),
                  TextButton.icon(
                    onPressed: () => _showAddBillDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add bill'),
                  ),
                ],
              ),
              if (state.recurringBills.isEmpty)
                const EmptyStateView(
                  icon: Icons.calendar_today_outlined,
                  title: AppStrings.emptyBillsTitle,
                  body: AppStrings.emptyBillsBody,
                )
              else
                ...state.recurringBills.map((bill) {
                  final paid = bill.isPaidForCycle(state.currentCycleKey);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: FintrixCard(
                      child: Row(
                        children: [
                          MonogramTile(name: bill.name),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(bill.name, style: textTheme.titleMedium),
                                Text(
                                  'Due day ${bill.dueDay} • ${paid ? 'Paid this cycle' : 'Unpaid'}',
                                  style: textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          FintrixAmountText(
                            amount: bill.amount,
                            hideAmounts: hideAmounts,
                          ),
                          if (!paid)
                            IconButton(
                              tooltip: 'Mark paid',
                              onPressed: () => state.markBillPaid(bill),
                              icon: const Icon(Icons.check_circle_outline),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final Money amount;
  final bool hideAmounts;

  const _SummaryRow({
    required this.label,
    required this.amount,
    required this.hideAmounts,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: textTheme.bodyLarge),
          FintrixAmountText(amount: amount, hideAmounts: hideAmounts),
        ],
      ),
    );
  }
}

class _DailySpendChartPainter extends CustomPainter {
  final List<int> dailyPaise;
  final Color lineColor;
  final Color gridColor;

  _DailySpendChartPainter({
    required this.dailyPaise,
    required this.lineColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      gridPaint,
    );
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      gridPaint,
    );

    if (dailyPaise.isEmpty) return;
    final maxVal = dailyPaise.reduce((a, b) => a > b ? a : b);
    if (maxVal <= 0) return;

    final path = Path();
    final stepX = dailyPaise.length > 1
        ? size.width / (dailyPaise.length - 1)
        : size.width;

    for (var i = 0; i < dailyPaise.length; i++) {
      final x = i * stepX;
      final ratio = dailyPaise[i] / maxVal;
      final y = size.height - (ratio * (size.height - 12)) - 6;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _DailySpendChartPainter oldDelegate) {
    return oldDelegate.dailyPaise != dailyPaise ||
        oldDelegate.lineColor != lineColor;
  }
}

