import 'package:flutter/material.dart';
import '../../../core/domain/ledger_entities.dart';
import '../../../core/domain/money.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/state/fintrix_state.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/fintrix_components.dart';

/// Three-step skippable onboarding (FR-ONB-01, FR-ONB-02).
class OnboardingScreen extends StatefulWidget {
  final FintrixState state;
  final VoidCallback onFinished;

  const OnboardingScreen({
    super.key,
    required this.state,
    required this.onFinished,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const List<String> _incomeTypes = [
    'Salaried',
    'Freelancer',
    'Student',
    'Retired',
    'Other',
  ];

  int _step = 0;
  late String _incomeType;
  final _incomeController = TextEditingController();
  late int _payDay;
  final _bankBalanceController = TextEditingController();
  final _cashBalanceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _incomeType = widget.state.settingsStore.incomeType;
    _payDay = widget.state.settingsStore.cycleStartDay;
    if (widget.state.settingsStore.monthlyIncomePaise > 0) {
      _incomeController.text =
          (widget.state.settingsStore.monthlyIncomePaise ~/ 100).toString();
    }
  }

  @override
  void dispose() {
    _incomeController.dispose();
    _bankBalanceController.dispose();
    _cashBalanceController.dispose();
    super.dispose();
  }

  Money _parseOrZero(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return Money.zero;
    try {
      final parsed = Money.parse(trimmed);
      return parsed.isNegative ? Money.zero : parsed;
    } catch (_) {
      return Money.zero;
    }
  }

  Future<void> _complete({required bool saveValues}) async {
    if (saveValues) {
      final income = _parseOrZero(_incomeController.text);
      await widget.state.settingsStore.setIncomeProfile(
        incomeType: _incomeType,
        monthlyIncomePaise: income.paise,
      );
      await widget.state.settingsStore.setCycleStartDay(_payDay);

      final bankAcc = widget.state.accounts
          .where((a) => a.type == AccountType.bank)
          .firstOrNull;
      final cashAcc = widget.state.accounts
          .where((a) => a.type == AccountType.cash)
          .firstOrNull;

      final bankBal = _parseOrZero(_bankBalanceController.text);
      if (bankAcc != null && bankBal.isPositive) {
        await widget.state.saveAccount(
          bankAcc.copyWith(openingBalance: bankBal),
        );
      }
      final cashBal = _parseOrZero(_cashBalanceController.text);
      if (cashAcc != null && cashBal.isPositive) {
        await widget.state.saveAccount(
          cashAcc.copyWith(openingBalance: cashBal),
        );
      }
    }
    await widget.state.settingsStore.setOnboardingDone(true);
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.onboardingTitle),
        backgroundColor: tokens.background,
        foregroundColor: tokens.text,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: () => _complete(saveValues: false),
            child: const Text(AppStrings.skip),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(
                value: (_step + 1) / 3,
                backgroundColor: tokens.hairline,
                color: tokens.accent,
              ),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: SingleChildScrollView(
                  child: switch (_step) {
                    0 => _buildStep1(textTheme),
                    1 => _buildStep2(textTheme),
                    _ => _buildStep3(textTheme),
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  if (_step > 0) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _step--),
                        child: const Text(AppStrings.back),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        if (_step < 2) {
                          setState(() => _step++);
                        } else {
                          _complete(saveValues: true);
                        }
                      },
                      child: const Text(AppStrings.skip),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        if (_step < 2) {
                          setState(() => _step++);
                        } else {
                          _complete(saveValues: true);
                        }
                      },
                      child: Text(
                        _step < 2 ? AppStrings.next : AppStrings.done,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1(TextTheme textTheme) {
    return FintrixCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.onboardingStep1Title, style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(AppStrings.onboardingStep1Body, style: textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: _incomeTypes
                .map(
                  (t) => FintrixChip(
                    label: t,
                    selected: _incomeType == t,
                    onTap: () => setState(() => _incomeType = t),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _incomeController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: AppStrings.monthlyIncomeLabel,
              prefixText: '₹ ',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2(TextTheme textTheme) {
    return FintrixCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.onboardingStep2Title, style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(AppStrings.onboardingStep2Body, style: textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<int>(
            initialValue: _payDay,
            decoration: const InputDecoration(
              labelText: AppStrings.cycleStartDay,
            ),
            items: List.generate(
              31,
              (i) => DropdownMenuItem(
                value: i + 1,
                child: Text('${AppStrings.dayPrefix} ${i + 1}'),
              ),
            ),
            onChanged: (v) {
              if (v != null) setState(() => _payDay = v);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStep3(TextTheme textTheme) {
    return FintrixCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.onboardingStep3Title, style: textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(AppStrings.onboardingStep3Body, style: textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _bankBalanceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Primary Bank opening balance',
              prefixText: '₹ ',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _cashBalanceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Cash opening balance',
              prefixText: '₹ ',
            ),
          ),
        ],
      ),
    );
  }
}

