import 'package:flutter/material.dart';

import '../../../core/domain/ledger_entities.dart';
import '../../../core/domain/money.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/state/fintrix_state.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/fintrix_components.dart';

/// Home tab (SRS Section 7 order: Safe-to-Spend, capture inbox, upcoming bills,
/// pocket/goal progress, recent activity).
class HomeScreen extends StatelessWidget {
  final FintrixState state;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenAdd;
  final VoidCallback onOpenActivity;
  final VoidCallback onOpenPlan;
  final VoidCallback onOpenCaptureInbox;

  const HomeScreen({
    super.key,
    required this.state,
    required this.onOpenSettings,
    required this.onOpenAdd,
    required this.onOpenActivity,
    required this.onOpenPlan,
    required this.onOpenCaptureInbox,
  });

  void _showCalculationSheet(BuildContext context) {
    final result = state.safeToSpend;
    final input = result.input;
    final hideAmounts = state.settingsStore.hideAmounts;
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: tokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.sheet),
        ),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.calculationTitle,
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.md),
                _CalcRow(
                  label: AppStrings.spendableBalanceLabel,
                  amount: input.spendableBalance,
                  hideAmounts: hideAmounts,
                ),
                _CalcRow(
                  label: '− ${AppStrings.unpaidBillsLabel}',
                  amount: input.unpaidBillsDueThisCycle,
                  hideAmounts: hideAmounts,
                ),
                _CalcRow(
                  label: '− ${AppStrings.goalContributionsLabel}',
                  amount: input.remainingGoalContributions,
                  hideAmounts: hideAmounts,
                ),
                _CalcRow(
                  label: '− ${AppStrings.reservedPocketsLabel}',
                  amount: input.reservedPockets,
                  hideAmounts: hideAmounts,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.daysLeftLabel,
                        style: textTheme.bodyLarge,
                      ),
                      Text(
                        '${input.daysLeftIncludingToday}',
                        style: textTheme.labelLarge,
                      ),
                    ],
                  ),
                ),
                const Divider(),
                _CalcRow(
                  label: AppStrings.dailySafeToSpendLabel,
                  amount: result.dailySafeToSpend,
                  hideAmounts: hideAmounts,
                  bold: true,
                ),
                if (result.hasShortfall) ...[
                  const SizedBox(height: AppSpacing.xs),
                  _CalcRow(
                    label: AppStrings.shortfallWarning,
                    amount: -result.shortfall,
                    hideAmounts: hideAmounts,
                    bold: true,
                  ),
                ],
              ],
            ),
          ),
        );
      },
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
        final sts = state.safeToSpend;
        final recent = state.transactions.take(5).toList();
        final pendingCapture = state.pendingCaptureEvents;
        final unpaidBills = state.unpaidBillsThisCycle;

        return Scaffold(
          appBar: AppBar(
            title: const Text(AppStrings.appName),
            backgroundColor: tokens.background,
            foregroundColor: tokens.text,
            elevation: 0,
            actions: [
              IconButton(
                key: const Key('home_hide_amounts_toggle'),
                tooltip: hideAmounts
                    ? AppStrings.showAmounts
                    : AppStrings.hideAmounts,
                onPressed: () =>
                    state.settingsStore.setHideAmounts(!hideAmounts),
                icon: Icon(
                  hideAmounts
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
              IconButton(
                key: const Key('home_settings_button'),
                tooltip: AppStrings.settings,
                onPressed: onOpenSettings,
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              // 1. Safe-to-Spend card
              FintrixCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppStrings.safeToSpendToday,
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        FintrixAmountText(
                          key: const Key('home_safe_to_spend_amount'),
                          amount: sts.dailySafeToSpend,
                          style: textTheme.displaySmall,
                          hideAmounts: hideAmounts,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          AppStrings.perDaySuffix,
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    if (sts.hasShortfall) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 16,
                            color: tokens.negative,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '${AppStrings.shortfallWarning}: ',
                            style: textTheme.bodyMedium?.copyWith(
                              color: tokens.negative,
                            ),
                          ),
                          FintrixAmountText(
                            amount: -sts.shortfall,
                            hideAmounts: hideAmounts,
                            style: textTheme.labelLarge,
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${sts.input.daysLeftIncludingToday} days left in cycle',
                          style: textTheme.bodyMedium,
                        ),
                        TextButton(
                          key: const Key('see_calculation_button'),
                          onPressed: () => _showCalculationSheet(context),
                          child: const Text(AppStrings.viewCalculation),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 2. Capture inbox banner (if any pending items)
              if (pendingCapture.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                FintrixCard(
                  onTap: onOpenCaptureInbox,
                  child: Row(
                    children: [
                      const MonogramTile(name: 'UPI'),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.captureInbox,
                              style: textTheme.titleMedium,
                            ),
                            Text(
                              '${pendingCapture.length} captured message(s) waiting for review',
                              style: textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ],

              // 3. Upcoming bills (if any unpaid)
              if (unpaidBills.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppStrings.upcomingBills,
                      style: textTheme.titleMedium,
                    ),
                    TextButton(
                      onPressed: onOpenPlan,
                      child: const Text(AppStrings.navPlan),
                    ),
                  ],
                ),
                ...unpaidBills.take(3).map(
                      (bill) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: FintrixCard(
                          onTap: onOpenPlan,
                          child: Row(
                            children: [
                              MonogramTile(name: bill.name),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      bill.name,
                                      style: textTheme.titleMedium,
                                    ),
                                    Text(
                                      'Due day ${bill.dueDay}',
                                      style: textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                              FintrixAmountText(
                                amount: bill.amount,
                                hideAmounts: hideAmounts,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],

              // 4. Recent activity (5 entries)
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.recentActivity,
                    style: textTheme.titleMedium,
                  ),
                  if (recent.isNotEmpty)
                    TextButton(
                      onPressed: onOpenActivity,
                      child: const Text(AppStrings.navActivity),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              if (recent.isEmpty)
                EmptyStateView(
                  icon: Icons.receipt_long_outlined,
                  title: AppStrings.emptyActivityTitle,
                  body: AppStrings.emptyActivityBody,
                  actionLabel: AppStrings.addTransaction,
                  onAction: onOpenAdd,
                )
              else
                ...recent.map((txn) {
                  final catName =
                      state.categoryById(txn.categoryId)?.name ?? 'Other';
                  final accName =
                      state.accountById(txn.accountId)?.name ?? 'Account';
                  final title =
                      txn.payee?.isNotEmpty == true ? txn.payee! : catName;
                  final signed = switch (txn.type) {
                    TransactionType.expense => -txn.amount,
                    TransactionType.income ||
                    TransactionType.refund =>
                      txn.amount,
                    TransactionType.transfer ||
                    TransactionType.adjustment =>
                      txn.amount,
                  };
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: FintrixCard(
                      onTap: onOpenActivity,
                      child: Row(
                        children: [
                          MonogramTile(name: title),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: textTheme.titleMedium),
                                Text(
                                  '$catName • $accName',
                                  style: textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          FintrixAmountText(
                            amount: signed,
                            hideAmounts: hideAmounts,
                            showPaise: txn.amount.paise % 100 != 0,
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

class _CalcRow extends StatelessWidget {
  final String label;
  final Money amount;
  final bool hideAmounts;
  final bool bold;

  const _CalcRow({
    required this.label,
    required this.amount,
    required this.hideAmounts,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: bold ? textTheme.titleMedium : textTheme.bodyLarge,
          ),
          FintrixAmountText(
            amount: amount,
            hideAmounts: hideAmounts,
            style: bold ? textTheme.titleMedium : textTheme.labelLarge,
          ),
        ],
      ),
    );
  }
}

