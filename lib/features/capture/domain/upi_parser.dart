import '../../../core/domain/money.dart';

enum CaptureDirection { debit, credit }

enum ParseRejectionReason {
  empty,
  otp,
  promotional,
  paymentRequest,
  failedOrPending,
  balanceAlert,
  futureDebitNotice,
  noAmountFound,
  noDirectionFound,
}

class CaptureCandidate {
  final String parserVersion;
  final Money amount;
  final CaptureDirection direction;
  final String? accountTail;
  final String? payee;
  final String? referenceNumber;
  final DateTime timestamp;
  final double confidence;

  const CaptureCandidate({
    required this.parserVersion,
    required this.amount,
    required this.direction,
    this.accountTail,
    this.payee,
    this.referenceNumber,
    required this.timestamp,
    required this.confidence,
  });
}

class ParseOutcome {
  final CaptureCandidate? candidate;
  final ParseRejectionReason? rejectionReason;

  const ParseOutcome.matched(this.candidate) : rejectionReason = null;
  const ParseOutcome.rejected(this.rejectionReason) : candidate = null;

  bool get isMatched => candidate != null;
}

/// Pure, offline, versioned bank/UPI message parser (FR-CAP-01, FR-CAP-09, FR-CAP-10).
class UpiParser {
  static const String parserVersion = '2.0.0';

  const UpiParser._();

  static final RegExp _otpRegex = RegExp(
    r'\b(otp|one[\s-]?time[\s-]?password|verification code|do not share)\b',
    caseSensitive: false,
  );
  static final RegExp _promoRegex = RegExp(
    r'\b(offer|cashback|win|discount|pre-approved|apply now|loan upto|voucher)\b',
    caseSensitive: false,
  );
  static final RegExp _requestRegex = RegExp(
    r'\b(has requested|collect request|payment request|approve to pay|requesting rs)\b',
    caseSensitive: false,
  );
  static final RegExp _failedRegex = RegExp(
    r'\b(failed|declined|unsuccessful|pending|timed out|could not be processed|reversed)\b',
    caseSensitive: false,
  );
  static final RegExp _futureDebitRegex = RegExp(
    r'\b(will be debited|scheduled to be debited|auto-?debit due|upcoming mandate)\b',
    caseSensitive: false,
  );
  static final RegExp _balanceAlertRegex = RegExp(
    r'^(?:your\s+)?(?:avl|available)\s+bal(?:ance)?\s+(?:in|is)\b',
    caseSensitive: false,
  );

  static final RegExp _amountRegex = RegExp(
    r'(?:rs\.?|inr|₹)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );
  static final RegExp _debitRegex = RegExp(
    r'\b(debited|spent|paid|sent|withdrawn|dr)\b',
    caseSensitive: false,
  );
  static final RegExp _creditRegex = RegExp(
    r'\b(credited|received|deposited|cr)\b',
    caseSensitive: false,
  );
  static final RegExp _accountTailRegex = RegExp(
    r'(?:a/c|acct|account|card|xx|x{2,4})[\s:*\-]*([0-9]{4})\b',
    caseSensitive: false,
  );
  static final RegExp _refRegex = RegExp(
    r'(?:utr|upi\s*ref(?:\s*no)?|ref(?:\s*no)?|txn\s*id)[\s:.\-#]*([a-z0-9]{8,22})',
    caseSensitive: false,
  );
  static final RegExp _payeeRegex = RegExp(
    r'(?:to|at|from|info[:\s]+upi/[a-z0-9]+/)\s*([A-Za-z0-9 &._-]{2,40})',
    caseSensitive: false,
  );

  static ParseOutcome parse(String rawText, {DateTime? receivedAt}) {
    final text = rawText.trim();
    if (text.isEmpty) {
      return const ParseOutcome.rejected(ParseRejectionReason.empty);
    }
    if (_otpRegex.hasMatch(text)) {
      return const ParseOutcome.rejected(ParseRejectionReason.otp);
    }
    if (_requestRegex.hasMatch(text)) {
      return const ParseOutcome.rejected(ParseRejectionReason.paymentRequest);
    }
    if (_failedRegex.hasMatch(text)) {
      return const ParseOutcome.rejected(ParseRejectionReason.failedOrPending);
    }
    if (_futureDebitRegex.hasMatch(text)) {
      return const ParseOutcome.rejected(
        ParseRejectionReason.futureDebitNotice,
      );
    }
    if (_balanceAlertRegex.hasMatch(text)) {
      return const ParseOutcome.rejected(ParseRejectionReason.balanceAlert);
    }
    if (_promoRegex.hasMatch(text) &&
        !_debitRegex.hasMatch(text) &&
        !_creditRegex.hasMatch(text)) {
      return const ParseOutcome.rejected(ParseRejectionReason.promotional);
    }

    final amountMatch = _amountRegex.firstMatch(text);
    if (amountMatch == null) {
      return const ParseOutcome.rejected(ParseRejectionReason.noAmountFound);
    }

    final hasDebit = _debitRegex.hasMatch(text);
    final hasCredit = _creditRegex.hasMatch(text);
    if (!hasDebit && !hasCredit) {
      return const ParseOutcome.rejected(ParseRejectionReason.noDirectionFound);
    }

    final direction =
        hasDebit ? CaptureDirection.debit : CaptureDirection.credit;
    final amount = Money.parse(amountMatch.group(1)!);
    final accountTail = _accountTailRegex.firstMatch(text)?.group(1);
    final reference = _refRegex.firstMatch(text)?.group(1);
    final payeeRaw = _payeeRegex.firstMatch(text)?.group(1)?.trim();

    var confidence = 0.60;
    if (reference != null) confidence += 0.25;
    if (accountTail != null) confidence += 0.10;
    if (payeeRaw != null && payeeRaw.isNotEmpty) confidence += 0.05;
    if (confidence > 1.0) confidence = 1.0;

    return ParseOutcome.matched(
      CaptureCandidate(
        parserVersion: parserVersion,
        amount: amount,
        direction: direction,
        accountTail: accountTail,
        payee: payeeRaw,
        referenceNumber: reference,
        timestamp: receivedAt ?? DateTime.now(),
        confidence: confidence,
      ),
    );
  }
}

