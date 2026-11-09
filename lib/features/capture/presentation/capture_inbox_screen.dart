import 'package:flutter/material.dart';

import '../../../core/domain/ledger_entities.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/state/fintrix_state.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/fintrix_components.dart';
import '../domain/dedupe_engine.dart';
import '../domain/upi_parser.dart';

/// Paste bank message, Share-to-FinTrix draft, and Review Inbox
/// (FR-CAP-01..03, FR-CAP-07..10).
class CaptureInboxScreen extends StatefulWidget {
  final FintrixState state;
  final String? initialSharedText;
  final CaptureSource initialSource;

  const CaptureInboxScreen({
    super.key,
    required this.state,
    this.initialSharedText,
    this.initialSource = CaptureSource.paste,
  });

  @override
  State<CaptureInboxScreen> createState() => _CaptureInboxScreenState();
}

class _CaptureInboxScreenState extends State<CaptureInboxScreen> {
  late final TextEditingController _textController;
  ParseOutcome? _previewOutcome;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(
      text: widget.initialSharedText ?? '',
    );
    if (widget.initialSharedText != null &&
        widget.initialSharedText!.trim().isNotEmpty) {
      _previewOutcome = UpiParser.parse(
        widget.initialSharedText!,
        receivedAt: widget.state.now,
      );
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  static String rejectionReasonText(ParseRejectionReason reason) {
    return switch (reason) {
      ParseRejectionReason.empty => 'Paste a bank or UPI message first.',
      ParseRejectionReason.otp =>
        'Ignored: OTP / verification messages are never stored.',
      ParseRejectionReason.promotional =>
        'Ignored: promotional or offer messages are not transactions.',
      ParseRejectionReason.paymentRequest =>
        'Ignored: payment/collect requests are not completed payments.',
      ParseRejectionReason.failedOrPending =>
        'Ignored: failed, declined, or pending payments are not posted.',
      ParseRejectionReason.balanceAlert =>
        'Ignored: balance-only alerts have no transaction amount.',
      ParseRejectionReason.futureDebitNotice =>
        'Ignored: upcoming auto-debit notices have not been debited yet.',
      ParseRejectionReason.noAmountFound =>
        'Could not find a rupee amount (e.g. Rs. 450 or ₹450) in this text.',
      ParseRejectionReason.noDirectionFound =>
        'Could not tell if this was a debit or credit.',
    };
  }

  void _preview() {
    setState(() {
      _statusMessage = null;
      _previewOutcome = UpiParser.parse(
        _textController.text,
        receivedAt: widget.state.now,
      );
    });
  }

  Future<void> _process() async {
    final text = _textController.text;
    final outcome = await widget.state.processCapturedText(
      text,
      source: widget.initialSource,
      receivedAt: widget.state.now,
    );

    if (!mounted) return;
    setState(() {
      _previewOutcome = outcome.parseOutcome;
    });

    if (!outcome.parseOutcome.isMatched) {
      setState(() {
        _statusMessage =
            rejectionReasonText(outcome.parseOutcome.rejectionReason!);
      });
      return;
    }

    if (outcome.dedupeDecision == DedupeDecision.duplicate) {
      setState(() {
        _statusMessage =
            'Duplicate skipped: a matching reference number already exists.';
      });
      return;
    }

    _textController.clear();
    _previewOutcome = null;

    if (outcome.autoPostedTransaction != null) {
      final txn = outcome.autoPostedTransaction!;
      setState(() {
        _statusMessage =
            'Auto-posted ${txn.amount.formatIndian()} (${(outcome.event!.confidence * 100).round()}% confidence).';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Auto-posted ${txn.amount.formatIndian()}'),
          action: SnackBarAction(
            label: AppStrings.undo,
            onPressed: () {
              widget.state.softDeleteTransaction(txn.id);
            },
          ),
        ),
      );
    } else {
      setState(() {
        _statusMessage =
            'Added to Review Inbox: ${outcome.event?.reviewReason ?? 'needs confirmation'}.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final pending = widget.state.pendingCaptureEvents;
        final hideAmounts = widget.state.settingsStore.hideAmounts;

        return Scaffold(
          appBar: AppBar(
            title: const Text(AppStrings.captureInbox),
            backgroundColor: tokens.background,
            foregroundColor: tokens.text,
            elevation: 0,
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              FintrixCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppStrings.pasteMessage, style: textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Paste a bank SMS or shared UPI alert. OTPs and unrelated text are never stored.',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      key: const Key('paste_message_field'),
                      controller: _textController,
                      maxLines: 3,
                      onChanged: (_) => _preview(),
                      decoration: const InputDecoration(
                        hintText:
                            'e.g. Rs.450.00 debited from A/c XX4210 to Swiggy. UPI Ref No 630512349876.',
                      ),
                    ),
                    if (_previewOutcome != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      if (!_previewOutcome!.isMatched)
                        Text(
                          rejectionReasonText(
                            _previewOutcome!.rejectionReason!,
                          ),
                          style: textTheme.bodyMedium?.copyWith(
                            color: tokens.negative,
                          ),
                        )
                      else ...[
                        _DraftPreview(
                          candidate: _previewOutcome!.candidate!,
                          hideAmounts: hideAmounts,
                        ),
                      ],
                    ],
                    if (_statusMessage != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        _statusMessage!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: tokens.accent,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('process_capture_button'),
                        onPressed: _process,
                        child: const Text('Parse & Capture'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Waiting for review (${pending.length})',
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              if (pending.isEmpty)
                const EmptyStateView(
                  icon: Icons.mark_email_read_outlined,
                  title: AppStrings.emptyCaptureTitle,
                  body: AppStrings.emptyCaptureBody,
                )
              else
                ...pending.map((event) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: FintrixCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              MonogramTile(
                                name: event.payee ?? event.direction.name,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      event.payee ??
                                          (event.direction ==
                                                  CaptureDirection.credit
                                              ? 'Credit'
                                              : 'Debit'),
                                      style: textTheme.titleMedium,
                                    ),
                                    Text(
                                      event.reviewReason ??
                                          '${(event.confidence * 100).round()}% confidence',
                                      style: textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                              FintrixAmountText(
                                amount: event.direction == CaptureDirection.debit
                                    ? -event.amount
                                    : event.amount,
                                hideAmounts: hideAmounts,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton(
                                onPressed: () =>
                                    widget.state.dismissCaptureEvent(event),
                                child: const Text('Dismiss'),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              FilledButton(
                                onPressed: () =>
                                    widget.state.confirmCaptureEvent(event),
                                child: const Text('Confirm & Post'),
                              ),
                            ],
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

class _DraftPreview extends StatelessWidget {
  final CaptureCandidate candidate;
  final bool hideAmounts;

  const _DraftPreview({
    required this.candidate,
    required this.hideAmounts,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.background,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: tokens.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Draft (${candidate.direction.name.toUpperCase()})',
                style: textTheme.labelLarge,
              ),
              Text(
                '${(candidate.confidence * 100).round()}% confidence',
                style: textTheme.bodyMedium,
              ),
            ],
          ),
          const SizedBox(height: 4),
          FintrixAmountText(
            amount: candidate.amount,
            hideAmounts: hideAmounts,
            showPaise: true,
          ),
          if (candidate.payee != null)
            Text('Payee: ${candidate.payee}', style: textTheme.bodyMedium),
          if (candidate.accountTail != null)
            Text(
              'Account: ••${candidate.accountTail}',
              style: textTheme.bodyMedium,
            ),
          if (candidate.referenceNumber != null)
            Text(
              'Ref: ${candidate.referenceNumber}',
              style: textTheme.bodyMedium,
            ),
        ],
      ),
    );
  }
}

