import 'package:flutter/material.dart';
import '../domain/money.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/fintrix_components.dart';

/// Gallery screen displaying every FinTrix 2.0 design token and component
/// in Light and Dark themes (Playbook Phase 3).
class DesignGalleryScreen extends StatefulWidget {
  const DesignGalleryScreen({super.key});

  @override
  State<DesignGalleryScreen> createState() => _DesignGalleryScreenState();
}

class _DesignGalleryScreenState extends State<DesignGalleryScreen> {
  bool _hideAmounts = false;
  int _selectedChip = 0;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.designGallery),
        backgroundColor: tokens.background,
        foregroundColor: tokens.text,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: _hideAmounts
                ? AppStrings.showAmounts
                : AppStrings.hideAmounts,
            onPressed: () => setState(() => _hideAmounts = !_hideAmounts),
            icon: Icon(
              _hideAmounts
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          FintrixCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.safeToSpendToday, style: textTheme.bodyMedium),
                const SizedBox(height: AppSpacing.xs),
                FintrixAmountText(
                  amount: const Money.fromPaise(142550),
                  style: textTheme.displaySmall,
                  hideAmounts: _hideAmounts,
                  showPaise: true,
                ),
                const SizedBox(height: AppSpacing.sm),
                FintrixAmountText(
                  amount: const Money.fromPaise(-383300),
                  style: textTheme.titleMedium,
                  hideAmounts: _hideAmounts,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FintrixChip(
                label: 'All',
                selected: _selectedChip == 0,
                onTap: () => setState(() => _selectedChip = 0),
              ),
              FintrixChip(
                label: 'UPI',
                selected: _selectedChip == 1,
                onTap: () => setState(() => _selectedChip = 1),
              ),
              FintrixChip(
                label: 'Review',
                selected: _selectedChip == 2,
                onTap: () => setState(() => _selectedChip = 2),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text(AppStrings.addTransaction)),
                    );
                  },
                  child: const Text(AppStrings.addTransaction),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text(AppStrings.pasteMessage)),
                    );
                  },
                  child: const Text(AppStrings.pasteMessage),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          FintrixCard(
            child: Row(
              children: [
                const MonogramTile(name: 'HDFC Bank'),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('HDFC Savings ••4210', style: textTheme.titleMedium),
                      Text('UPI debit', style: textTheme.bodyMedium),
                    ],
                  ),
                ),
                FintrixAmountText(
                  amount: const Money.fromPaise(-45000),
                  hideAmounts: _hideAmounts,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const EmptyStateView(
            icon: Icons.receipt_long_outlined,
            title: AppStrings.emptyActivityTitle,
            body: AppStrings.emptyActivityBody,
          ),
        ],
      ),
    );
  }
}

