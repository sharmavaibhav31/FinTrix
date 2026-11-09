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
import '../../plan/domain/safe_to_spend.dart' show RunwayCalculator, RunwayInput;

/// Wealth tab: Net worth, accounts + reconcile, pockets + runway, goals,
/// and manual holdings with value age (FR-ACC-04, FR-BUD-07, FR-SAV-01, FR-INV-01..04).
class WealthScreen extends StatelessWidget {
  static const _uuid = Uuid();
  final FintrixState state;

  const WealthScreen({super.key, required this.state});

  void _showReconcileDialog(BuildContext context, Account account) {
    final current = state.balanceForAccount(account);
    final controller = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reconcile ${account.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('App balance: ${current.formatIndian(showPaise: true)}'),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true, signed: true),
              decoration: const InputDecoration(
                labelText: 'Real balance',
                prefixText: '₹ ',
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
              try {
                final real = Money.parse(controller.text);
                await state.reconcileAccount(account, real);
                if (ctx.mounted) Navigator.of(ctx).pop();
              } catch (_) {
                return;
              }
            },
            child: const Text(AppStrings.save),
          ),
        ],
      ),
    );
  }

  void _showAddAccountDialog(BuildContext context) {
    final nameController = TextEditingController();
    final balanceController = TextEditingController(text: '0');
    final last4Controller = TextEditingController();
    var type = AccountType.bank;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add account'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Account name'),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<AccountType>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: AccountType.values
                      .map(
                        (t) => DropdownMenuItem(value: t, child: Text(t.name)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => type = v);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: balanceController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Opening balance',
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: last4Controller,
                  maxLength: 4,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Last 4 digits (optional)',
                  ),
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
                  final opening = balanceController.text.trim().isEmpty
                      ? Money.zero
                      : Money.parse(balanceController.text);
                  final last4 = last4Controller.text.trim();
                  await state.saveAccount(
                    Account(
                      id: _uuid.v4(),
                      name: name,
                      type: type,
                      openingBalance: opening,
                      last4Digits: last4.length == 4 ? last4 : null,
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

  void _showAddPocketDialog(BuildContext context) {
    final nameController = TextEditingController();
    final reservedController = TextEditingController();
    final upfrontController = TextEditingController(text: '0');
    final drawController = TextEditingController();
    final monthsController = TextEditingController(text: '6');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add pocket'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Pocket name'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: reservedController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Reserved balance',
                  prefixText: '₹ ',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: upfrontController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Upfront costs (deposit, etc.)',
                  prefixText: '₹ ',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: drawController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Monthly draw',
                  prefixText: '₹ ',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: monthsController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Target months'),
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
                final reserved = Money.parse(reservedController.text);
                final upfront = upfrontController.text.trim().isEmpty
                    ? Money.zero
                    : Money.parse(upfrontController.text);
                final draw = Money.parse(drawController.text);
                final months = int.tryParse(monthsController.text.trim()) ?? 0;
                if (!draw.isPositive || months <= 0) return;
                await state.savePocket(
                  Pocket(
                    id: _uuid.v4(),
                    name: name,
                    reservedAmount: reserved,
                    upfrontCosts: upfront,
                    monthlyDraw: draw,
                    targetMonths: months,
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
    );
  }

  void _showAddGoalDialog(BuildContext context) {
    final nameController = TextEditingController();
    final targetController = TextEditingController();
    final currentController = TextEditingController(text: '0');
    var targetDate = state.now.add(const Duration(days: 180));

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add savings goal'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Goal name'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: targetController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Target amount',
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: currentController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Saved so far',
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Target date'),
                  subtitle: Text(DateFormat('d MMM y').format(targetDate)),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: targetDate,
                      firstDate: state.now,
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setDialogState(() => targetDate = picked);
                    }
                  },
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
                  final target = Money.parse(targetController.text);
                  final current = currentController.text.trim().isEmpty
                      ? Money.zero
                      : Money.parse(currentController.text);
                  if (!target.isPositive) return;
                  await state.saveGoal(
                    SavingsGoal(
                      id: _uuid.v4(),
                      name: name,
                      targetAmount: target,
                      currentAmount: current,
                      targetDate: targetDate,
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

  void _showAddHoldingDialog(BuildContext context) {
    final nameController = TextEditingController();
    final investedController = TextEditingController();
    final currentController = TextEditingController();
    var type = HoldingType.fd;
    var asOfDate = state.now;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add manual holding'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Holding name'),
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<HoldingType>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: HoldingType.values
                      .map(
                        (t) => DropdownMenuItem(value: t, child: Text(t.name)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => type = v);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: investedController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Invested amount',
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: currentController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Current value',
                    prefixText: '₹ ',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('As-of date'),
                  subtitle: Text(DateFormat('d MMM y').format(asOfDate)),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: asOfDate,
                      firstDate: DateTime(2000),
                      lastDate: state.now,
                    );
                    if (picked != null) {
                      setDialogState(() => asOfDate = picked);
                    }
                  },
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
                  final invested = Money.parse(investedController.text);
                  final current = Money.parse(currentController.text);
                  await state.saveHolding(
                    Holding(
                      id: _uuid.v4(),
                      name: name,
                      type: type,
                      investedAmount: invested,
                      currentValue: current,
                      asOfDate: asOfDate,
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
        final nw = state.netWorthSummary;

        return Scaffold(
          appBar: AppBar(
            title: const Text(AppStrings.navWealth),
            backgroundColor: tokens.background,
            foregroundColor: tokens.text,
            elevation: 0,
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              // Net Worth card
              FintrixCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Net worth', style: textTheme.bodyMedium),
                    const SizedBox(height: AppSpacing.xs),
                    FintrixAmountText(
                      amount: nw.netWorth,
                      style: textTheme.displaySmall,
                      hideAmounts: hideAmounts,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Assets: ${hideAmounts ? '₹••••' : nw.totalAssets.formatIndian()}',
                          style: textTheme.bodyMedium,
                        ),
                        Text(
                          'Liabilities: ${hideAmounts ? '₹••••' : nw.totalLiabilities.formatIndian()}',
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Accounts
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Accounts', style: textTheme.titleMedium),
                  TextButton.icon(
                    onPressed: () => _showAddAccountDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add account'),
                  ),
                ],
              ),
              ...state.activeAccounts.map((acc) {
                final bal = state.balanceForAccount(acc);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: FintrixCard(
                    child: Row(
                      children: [
                        MonogramTile(name: acc.name),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                acc.last4Digits != null
                                    ? '${acc.name} ••${acc.last4Digits}'
                                    : acc.name,
                                style: textTheme.titleMedium,
                              ),
                              Text(acc.type.name, style: textTheme.bodyMedium),
                            ],
                          ),
                        ),
                        FintrixAmountText(
                          amount: bal,
                          hideAmounts: hideAmounts,
                        ),
                        IconButton(
                          tooltip: 'Reconcile',
                          onPressed: () => _showReconcileDialog(context, acc),
                          icon: const Icon(Icons.tune),
                        ),
                      ],
                    ),
                  ),
                );
              }),

              // Pockets & Runway
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Pockets & runway', style: textTheme.titleMedium),
                  TextButton.icon(
                    onPressed: () => _showAddPocketDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add pocket'),
                  ),
                ],
              ),
              if (state.pockets.isEmpty)
                const EmptyStateView(
                  icon: Icons.wallet_outlined,
                  title: 'No pockets yet',
                  body:
                      'Earmark funds and calculate how many months your runway lasts.',
                )
              else
                ...state.pockets.map((pocket) {
                  final runway = RunwayCalculator.calculate(
                    RunwayInput(
                      pocketBalance: pocket.reservedAmount,
                      upfrontCosts: pocket.upfrontCosts,
                      monthlyDraw: pocket.monthlyDraw,
                      targetMonths: pocket.targetMonths,
                    ),
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: FintrixCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(pocket.name, style: textTheme.titleMedium),
                              FintrixAmountText(
                                amount: pocket.reservedAmount,
                                hideAmounts: hideAmounts,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Available: ${hideAmounts ? '₹••••' : runway.availableAfterUpfront.formatIndian()} • Covers ${runway.fullMonthsCovered} of ${pocket.targetMonths} months',
                            style: textTheme.bodyMedium,
                          ),
                          if (runway.shortfall.isPositive)
                            Text(
                              'Shortfall: ${hideAmounts ? '₹••••' : runway.shortfall.formatIndian()} (top-up ${hideAmounts ? '₹••••' : runway.monthlyTopUpNeeded.formatIndian()}/mo)',
                              style: textTheme.bodyMedium?.copyWith(
                                color: tokens.negative,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),

              // Goals
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Goals', style: textTheme.titleMedium),
                  TextButton.icon(
                    onPressed: () => _showAddGoalDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add goal'),
                  ),
                ],
              ),
              if (state.goals.isEmpty)
                const EmptyStateView(
                  icon: Icons.flag_outlined,
                  title: 'No savings goals yet',
                  body: 'Set a target amount and date to track monthly savings needed.',
                )
              else
                ...state.goals.map((goal) {
                  final reqMonthly = goal.requiredMonthlyAmount(state.now);
                  final progress = goal.targetAmount.isPositive
                      ? (goal.currentAmount.paise / goal.targetAmount.paise)
                          .clamp(0.0, 1.0)
                      : 0.0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: FintrixCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(goal.name, style: textTheme.titleMedium),
                              Text(
                                DateFormat('MMM y').format(goal.targetDate),
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${hideAmounts ? '₹••••' : goal.currentAmount.formatIndian()} / ${hideAmounts ? '₹••••' : goal.targetAmount.formatIndian()} • Need ${hideAmounts ? '₹••••' : reqMonthly.formatIndian()}/mo',
                            style: textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          LinearProgressIndicator(
                            value: progress,
                            backgroundColor: tokens.hairline,
                            color: tokens.accent,
                          ),
                        ],
                      ),
                    ),
                  );
                }),

              // Manual Holdings
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Manual holdings', style: textTheme.titleMedium),
                  TextButton.icon(
                    onPressed: () => _showAddHoldingDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add holding'),
                  ),
                ],
              ),
              if (state.holdings.isEmpty)
                const EmptyStateView(
                  icon: Icons.account_balance_outlined,
                  title: 'No holdings yet',
                  body:
                      'Record FDs, PPF, EPF, NPS, or funds manually with as-of dates.',
                )
              else
                ...state.holdings.map((h) {
                  final ageDays = h.ageInDays(state.now);
                  final stale = h.isStale(state.now);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: FintrixCard(
                      child: Row(
                        children: [
                          MonogramTile(name: h.name),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(h.name, style: textTheme.titleMedium),
                                Text(
                                  '${h.type.name.toUpperCase()} • ${ageDays}d old${stale ? ' (stale)' : ''}',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: stale
                                        ? tokens.negative
                                        : tokens.mutedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FintrixAmountText(
                            amount: h.currentValue,
                            hideAmounts: hideAmounts,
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
