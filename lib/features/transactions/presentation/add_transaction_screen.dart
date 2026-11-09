import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/domain/ledger_entities.dart';
import '../../../core/domain/money.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/state/fintrix_state.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/fintrix_components.dart';

/// Add or edit transaction screen (FR-TXN-01..04).
///
/// An expense takes 3 taps or fewer after entering the amount, using last-used
/// defaults for category and account.
class AddTransactionScreen extends StatefulWidget {
  final FintrixState state;
  final LedgerTransaction? editing;
  final VoidCallback? onOpenPasteMessage;

  const AddTransactionScreen({
    super.key,
    required this.state,
    this.editing,
    this.onOpenPasteMessage,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  static const int _maxRupeesDigits = 9; // Up to 99,99,99,999.99

  late TransactionType _type;
  late String _amountInput;
  late String _accountId;
  String? _destinationAccountId;
  late String _categoryId;
  late DateTime _date;
  final _payeeController = TextEditingController();
  final _noteController = TextEditingController();
  String? _validationError;

  bool get _isEditing => widget.editing != null;

  @override
  void initState() {
    super.initState();
    _initFields();
  }

  void _initFields() {
    final editing = widget.editing;
    final accounts = widget.state.activeAccounts;
    final categories = widget.state.activeCategories;

    if (editing != null) {
      _type = editing.type == TransactionType.transfer
          ? TransactionType.transfer
          : (editing.type == TransactionType.income
              ? TransactionType.income
              : TransactionType.expense);
      final absPaise = editing.amount.abs().paise;
      final rupees = absPaise ~/ 100;
      final paise = absPaise % 100;
      _amountInput = paise == 0
          ? rupees.toString()
          : '$rupees.${paise.toString().padLeft(2, '0')}';
      _accountId = editing.accountId;
      _destinationAccountId = editing.destinationAccountId;
      _categoryId = editing.categoryId;
      _date = editing.timestamp;
      _payeeController.text = editing.payee ?? '';
      _noteController.text = editing.note ?? '';
    } else {
      _type = TransactionType.expense;
      _amountInput = '';
      _accountId = widget.state.settingsStore.lastAccountId ??
          (accounts.isNotEmpty ? accounts.first.id : 'acc_bank_primary');
      if (accounts.every((a) => a.id != _accountId) && accounts.isNotEmpty) {
        _accountId = accounts.first.id;
      }
      _destinationAccountId = accounts.length > 1
          ? accounts.firstWhere((a) => a.id != _accountId).id
          : null;
      _categoryId = widget.state.settingsStore.lastCategoryId ??
          (categories.isNotEmpty ? categories.first.id : 'cat_food');
      _date = widget.state.now;
      _payeeController.clear();
      _noteController.clear();
    }
    _validationError = null;
  }

  @override
  void dispose() {
    _payeeController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onKeyTap(String key) {
    setState(() {
      _validationError = null;
      if (key == '⌫') {
        if (_amountInput.isNotEmpty) {
          _amountInput = _amountInput.substring(0, _amountInput.length - 1);
        }
        return;
      }
      if (key == '.') {
        if (_amountInput.contains('.')) return;
        _amountInput = _amountInput.isEmpty ? '0.' : '$_amountInput.';
        return;
      }
      // Numeric digit
      if (_amountInput.contains('.')) {
        final parts = _amountInput.split('.');
        if (parts[1].length >= 2) return;
      } else {
        if (_amountInput.length >= _maxRupeesDigits) return;
        if (_amountInput == '0') {
          _amountInput = key;
          return;
        }
      }
      _amountInput += key;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _date.hour,
          _date.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    if (_amountInput.trim().isEmpty) {
      setState(() => _validationError = AppStrings.invalidAmountError);
      return;
    }

    final Money parsed;
    try {
      parsed = Money.parse(_amountInput);
    } catch (_) {
      setState(() => _validationError = AppStrings.invalidAmountError);
      return;
    }

    if (parsed.paise <= 0) {
      setState(() => _validationError = AppStrings.invalidAmountError);
      return;
    }
    if (parsed.paise > 99999999999) {
      setState(() => _validationError = AppStrings.amountTooLargeError);
      return;
    }

    if (_type == TransactionType.transfer) {
      if (_destinationAccountId == null || _destinationAccountId == _accountId) {
        setState(() => _validationError = AppStrings.sameAccountTransferError);
        return;
      }
    }

    if (_isEditing) {
      final updated = widget.editing!.copyWith(
        type: _type,
        amount: parsed,
        timestamp: _date,
        accountId: _accountId,
        destinationAccountId:
            _type == TransactionType.transfer ? _destinationAccountId : null,
        categoryId: _type == TransactionType.transfer ? 'cat_other' : _categoryId,
        payee: _payeeController.text.trim().isEmpty
            ? null
            : _payeeController.text.trim(),
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
      );
      await widget.state.updateTransaction(updated);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.entryUpdated)),
      );
      return;
    }

    final saved = await widget.state.addTransaction(
      type: _type,
      amount: parsed,
      timestamp: _date,
      accountId: _accountId,
      destinationAccountId:
          _type == TransactionType.transfer ? _destinationAccountId : null,
      categoryId: _type == TransactionType.transfer ? 'cat_other' : _categoryId,
      payee: _payeeController.text,
      note: _noteController.text,
    );

    if (!mounted) return;
    setState(_initFields);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${AppStrings.entrySaved}: ${saved.amount.formatIndian()}',
        ),
        action: SnackBarAction(
          label: AppStrings.undo,
          onPressed: () {
            widget.state.softDeleteTransaction(saved.id);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accounts = widget.state.activeAccounts;
    final categories = widget.state.activeCategories
        .where((c) =>
            _type == TransactionType.income ? c.isIncome || c.id == 'cat_other' : !c.isIncome)
        .toList();

    if (categories.isNotEmpty &&
        categories.every((c) => c.id != _categoryId)) {
      _categoryId = categories.first.id;
    }

    final displayAmount = _amountInput.isEmpty ? '0' : _amountInput;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? AppStrings.editEntryTitle : AppStrings.addTransaction,
        ),
        backgroundColor: tokens.background,
        foregroundColor: tokens.text,
        elevation: 0,
        actions: [
          if (!_isEditing && widget.onOpenPasteMessage != null)
            IconButton(
              tooltip: AppStrings.pasteMessage,
              onPressed: widget.onOpenPasteMessage,
              icon: const Icon(Icons.content_paste_go_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  SegmentedButton<TransactionType>(
                    segments: const [
                      ButtonSegment(
                        value: TransactionType.expense,
                        label: Text(AppStrings.expenseLabel),
                      ),
                      ButtonSegment(
                        value: TransactionType.income,
                        label: Text(AppStrings.incomeLabel),
                      ),
                      ButtonSegment(
                        value: TransactionType.transfer,
                        label: Text(AppStrings.transferLabel),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: (sel) {
                      if (sel.isNotEmpty) {
                        setState(() {
                          _type = sel.first;
                          _validationError = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FintrixCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '₹',
                              style: textTheme.headlineSmall?.copyWith(
                                color: tokens.mutedText,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                displayAmount,
                                style: textTheme.displaySmall?.copyWith(
                                  color: _amountInput.isEmpty
                                      ? tokens.mutedText
                                      : tokens.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_validationError != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _validationError!,
                            style: textTheme.bodyMedium?.copyWith(
                              color: tokens.negative,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (_type != TransactionType.transfer) ...[
                    Text(AppStrings.categoryLabel, style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: categories
                          .map(
                            (c) => FintrixChip(
                              label: c.name,
                              selected: _categoryId == c.id,
                              onTap: () => setState(() => _categoryId = c.id),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: accounts.any((a) => a.id == _accountId)
                              ? _accountId
                              : null,
                          decoration: InputDecoration(
                            labelText: _type == TransactionType.transfer
                                ? AppStrings.fromAccountLabel
                                : AppStrings.accountLabel,
                          ),
                          items: accounts
                              .map(
                                (a) => DropdownMenuItem(
                                  value: a.id,
                                  child: Text(a.name),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _accountId = v);
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      FintrixChip(
                        icon: Icons.calendar_today_outlined,
                        label: DateFormat('d MMM').format(_date),
                        onTap: _pickDate,
                      ),
                    ],
                  ),
                  if (_type == TransactionType.transfer) ...[
                    const SizedBox(height: AppSpacing.sm),
                    DropdownButtonFormField<String>(
                      initialValue: accounts.any(
                        (a) => a.id == _destinationAccountId,
                      )
                          ? _destinationAccountId
                          : null,
                      decoration: const InputDecoration(
                        labelText: AppStrings.toAccountLabel,
                      ),
                      items: accounts
                          .map(
                            (a) => DropdownMenuItem(
                              value: a.id,
                              child: Text(a.name),
                            ),
                          )
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _destinationAccountId = v),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _payeeController,
                          decoration: const InputDecoration(
                            hintText: AppStrings.payeeHint,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: TextField(
                          controller: _noteController,
                          decoration: const InputDecoration(
                            hintText: AppStrings.noteHint,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _NumericKeypad(onKeyTap: _onKeyTap),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.md,
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('save_transaction_button'),
                  onPressed: _save,
                  child: const Text(AppStrings.save),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumericKeypad extends StatelessWidget {
  final ValueChanged<String> onKeyTap;

  const _NumericKeypad({required this.onKeyTap});

  static const _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['.', '0', '⌫'],
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(top: BorderSide(color: tokens.hairline)),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: _rows
            .map(
              (row) => Row(
                children: row
                    .map(
                      (k) => Expanded(
                        child: InkWell(
                          key: Key('keypad_$k'),
                          onTap: () => onKeyTap(k),
                          borderRadius:
                              BorderRadius.circular(AppRadii.control),
                          child: Container(
                            height: 44,
                            alignment: Alignment.center,
                            child: Text(
                              k,
                              style: textTheme.titleMedium,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            )
            .toList(),
      ),
    );
  }
}

