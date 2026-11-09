import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/domain/ledger_entities.dart';
import '../../../core/domain/money.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/state/fintrix_state.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/fintrix_components.dart';
import 'add_transaction_screen.dart';

/// Activity tab: searchable, filterable, day-grouped ledger (FR-TXN-04, FR-TXN-09).
class ActivityScreen extends StatefulWidget {
  final FintrixState state;
  final VoidCallback onOpenAdd;

  const ActivityScreen({
    super.key,
    required this.state,
    required this.onOpenAdd,
  });

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  final _searchController = TextEditingController();
  TransactionType? _typeFilter;
  String? _accountFilter;
  String? _categoryFilter;
  CaptureSource? _sourceFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<LedgerTransaction> _filteredTransactions() {
    final query = _searchController.text.trim().toLowerCase();
    return widget.state.transactions.where((t) {
      if (_typeFilter != null && t.type != _typeFilter) return false;
      if (_accountFilter != null &&
          t.accountId != _accountFilter &&
          t.destinationAccountId != _accountFilter) {
        return false;
      }
      if (_categoryFilter != null && t.categoryId != _categoryFilter) {
        return false;
      }
      if (_sourceFilter != null && t.source != _sourceFilter) return false;
      if (query.isNotEmpty) {
        final catName =
            widget.state.categoryById(t.categoryId)?.name.toLowerCase() ?? '';
        final accName =
            widget.state.accountById(t.accountId)?.name.toLowerCase() ?? '';
        final payee = (t.payee ?? '').toLowerCase();
        final note = (t.note ?? '').toLowerCase();
        final amt = t.amount.formatIndian(showPaise: true).toLowerCase();
        if (!catName.contains(query) &&
            !accName.contains(query) &&
            !payee.contains(query) &&
            !note.contains(query) &&
            !amt.contains(query)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  String _dayHeader(DateTime dt, DateTime now) {
    final d = DateTime(dt.year, dt.month, dt.day);
    final today = DateTime(now.year, now.month, now.day);
    if (d == today) return 'Today';
    if (d == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return DateFormat('EEE, d MMM y').format(d);
  }

  Money _displaySignedAmount(LedgerTransaction t) {
    return switch (t.type) {
      TransactionType.expense => -t.amount,
      TransactionType.income || TransactionType.refund => t.amount,
      TransactionType.transfer => t.amount,
      TransactionType.adjustment => t.amount,
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final hideAmounts = widget.state.settingsStore.hideAmounts;
        final items = _filteredTransactions();

        // Group by day preserving descending order
        final grouped = <String, List<LedgerTransaction>>{};
        for (final txn in items) {
          final key = _dayHeader(txn.timestamp, widget.state.now);
          grouped.putIfAbsent(key, () => []).add(txn);
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text(AppStrings.navActivity),
            backgroundColor: tokens.background,
            foregroundColor: tokens.text,
            elevation: 0,
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: AppStrings.searchEntriesHint,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close),
                          )
                        : null,
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Row(
                  children: [
                    FintrixChip(
                      label: AppStrings.allLabel,
                      selected: _typeFilter == null &&
                          _accountFilter == null &&
                          _categoryFilter == null &&
                          _sourceFilter == null,
                      onTap: () => setState(() {
                        _typeFilter = null;
                        _accountFilter = null;
                        _categoryFilter = null;
                        _sourceFilter = null;
                      }),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    FintrixChip(
                      label: AppStrings.expenseLabel,
                      selected: _typeFilter == TransactionType.expense,
                      onTap: () => setState(() {
                        _typeFilter = _typeFilter == TransactionType.expense
                            ? null
                            : TransactionType.expense;
                      }),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    FintrixChip(
                      label: AppStrings.incomeLabel,
                      selected: _typeFilter == TransactionType.income,
                      onTap: () => setState(() {
                        _typeFilter = _typeFilter == TransactionType.income
                            ? null
                            : TransactionType.income;
                      }),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    FintrixChip(
                      label: AppStrings.transferLabel,
                      selected: _typeFilter == TransactionType.transfer,
                      onTap: () => setState(() {
                        _typeFilter = _typeFilter == TransactionType.transfer
                            ? null
                            : TransactionType.transfer;
                      }),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    ...widget.state.activeAccounts.map(
                      (a) => Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.xs),
                        child: FintrixChip(
                          label: a.name,
                          selected: _accountFilter == a.id,
                          onTap: () => setState(() {
                            _accountFilter =
                                _accountFilter == a.id ? null : a.id;
                          }),
                        ),
                      ),
                    ),
                    ...widget.state.activeCategories.take(6).map(
                          (c) => Padding(
                            padding:
                                const EdgeInsets.only(right: AppSpacing.xs),
                            child: FintrixChip(
                              label: c.name,
                              selected: _categoryFilter == c.id,
                              onTap: () => setState(() {
                                _categoryFilter =
                                    _categoryFilter == c.id ? null : c.id;
                              }),
                            ),
                          ),
                        ),
                    FintrixChip(
                      label: 'Paste/Share',
                      selected: _sourceFilter == CaptureSource.paste,
                      onTap: () => setState(() {
                        _sourceFilter = _sourceFilter == CaptureSource.paste
                            ? null
                            : CaptureSource.paste;
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: widget.state.transactions.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: EmptyStateView(
                            icon: Icons.receipt_long_outlined,
                            title: AppStrings.emptyActivityTitle,
                            body: AppStrings.emptyActivityBody,
                            actionLabel: AppStrings.addTransaction,
                            onAction: widget.onOpenAdd,
                          ),
                        ),
                      )
                    : items.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: const EmptyStateView(
                                icon: Icons.filter_list_off_outlined,
                                title: 'No matching entries',
                                body:
                                    'Try clearing your search or filter chips.',
                              ),
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            children: grouped.entries.expand((entry) {
                              return [
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: AppSpacing.sm,
                                    bottom: AppSpacing.xs,
                                  ),
                                  child: Text(
                                    entry.key,
                                    style: textTheme.bodyMedium,
                                  ),
                                ),
                                ...entry.value.map((txn) {
                                  final catName = widget.state
                                          .categoryById(txn.categoryId)
                                          ?.name ??
                                      'Other';
                                  final accName = widget.state
                                          .accountById(txn.accountId)
                                          ?.name ??
                                      'Account';
                                  final title = txn.payee?.isNotEmpty == true
                                      ? txn.payee!
                                      : catName;
                                  final subtitle =
                                      '$catName • $accName • ${txn.source.name}';

                                  return Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.sm,
                                    ),
                                    child: Dismissible(
                                      key: Key('txn_${txn.id}'),
                                      direction: DismissDirection.endToStart,
                                      background: Container(
                                        alignment: Alignment.centerRight,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.md,
                                        ),
                                        decoration: BoxDecoration(
                                          color: tokens.negative,
                                          borderRadius: BorderRadius.circular(
                                            AppRadii.card,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.delete_outline,
                                          color: tokens.surface,
                                        ),
                                      ),
                                      onDismissed: (_) async {
                                        await widget.state
                                            .softDeleteTransaction(txn.id);
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: const Text(
                                              AppStrings.entryDeleted,
                                            ),
                                            action: SnackBarAction(
                                              label: AppStrings.undo,
                                              onPressed: () {
                                                widget.state
                                                    .restoreTransaction(txn.id);
                                              },
                                            ),
                                          ),
                                        );
                                      },
                                      child: FintrixCard(
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) =>
                                                  AddTransactionScreen(
                                                state: widget.state,
                                                editing: txn,
                                              ),
                                            ),
                                          );
                                        },
                                        child: Row(
                                          children: [
                                            MonogramTile(name: title),
                                            const SizedBox(
                                              width: AppSpacing.md,
                                            ),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    title,
                                                    style:
                                                        textTheme.titleMedium,
                                                  ),
                                                  Text(
                                                    subtitle,
                                                    style: textTheme.bodyMedium,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            FintrixAmountText(
                                              amount: _displaySignedAmount(txn),
                                              hideAmounts: hideAmounts,
                                              showPaise:
                                                  txn.amount.paise % 100 != 0,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ];
                            }).toList(),
                          ),
              ),
            ],
          ),
        );
      },
    );
  }
}

