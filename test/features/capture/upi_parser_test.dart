import 'package:expense_manager/core/domain/money.dart';
import 'package:expense_manager/features/capture/domain/dedupe_engine.dart';
import 'package:expense_manager/features/capture/domain/upi_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UpiParser (FR-CAP-01, FR-CAP-09, FR-CAP-10)', () {
    test('parses valid UPI debit SMS with reference and account tail', () {
      final outcome = UpiParser.parse(
        'Rs.450.00 debited from A/c XX4210 on 31-10-26 to Swiggy. UPI Ref No 630512349876.',
        receivedAt: DateTime(2026, 10, 31, 12, 30),
      );
      expect(outcome.isMatched, isTrue);
      final c = outcome.candidate!;
      expect(c.amount, const Money.fromRupees(450));
      expect(c.direction, CaptureDirection.debit);
      expect(c.accountTail, '4210');
      expect(c.referenceNumber, '630512349876');
      expect(c.confidence, greaterThanOrEqualTo(0.95));
    });

    test('parses valid salary credit SMS', () {
      final outcome = UpiParser.parse(
        'INR 60,000.00 credited to A/c XX1102 on 31-10-26. Ref 9988776655.',
      );
      expect(outcome.isMatched, isTrue);
      expect(outcome.candidate!.direction, CaptureDirection.credit);
      expect(outcome.candidate!.amount, const Money.fromRupees(60000));
    });

    test('rejects OTPs, collect requests, failed txns, future debits, balance alerts', () {
      expect(
        UpiParser.parse('482910 is your OTP for Rs.500 txn. Do not share.')
            .rejectionReason,
        ParseRejectionReason.otp,
      );
      expect(
        UpiParser.parse('Ramesh has requested Rs.1200 via UPI. Approve to pay.')
            .rejectionReason,
        ParseRejectionReason.paymentRequest,
      );
      expect(
        UpiParser.parse('Your UPI payment of Rs.300 has failed. Ref 12345678.')
            .rejectionReason,
        ParseRejectionReason.failedOrPending,
      );
      expect(
        UpiParser.parse('Rs.1,999 will be debited from A/c XX4210 on 05-11-26.')
            .rejectionReason,
        ParseRejectionReason.futureDebitNotice,
      );
      expect(
        UpiParser.parse('Avl bal in A/c XX4210 is Rs.25,400.00.')
            .rejectionReason,
        ParseRejectionReason.balanceAlert,
      );
    });
  });

  group('DedupeEngine (FR-CAP-07)', () {
    test('dedupes identical reference number and flags same-amount time-window pairs for review', () {
      final first = UpiParser.parse(
        'Rs.200 debited from A/c XX4210 to Chai Point. UPI Ref No 111122223333.',
        receivedAt: DateTime(2026, 10, 31, 10, 0),
      ).candidate!;

      final sameRefFromNotif = UpiParser.parse(
        'Paid ₹200 from XX4210. Ref 111122223333.',
        receivedAt: DateTime(2026, 10, 31, 10, 1),
      ).candidate!;

      final twoMinutesLaterNoRef = UpiParser.parse(
        'Rs.200 debited from A/c XX4210 to Chai Point.',
        receivedAt: DateTime(2026, 10, 31, 10, 2),
      ).candidate!;

      expect(
        DedupeEngine.evaluate(sameRefFromNotif, [first]).decision,
        DedupeDecision.duplicate,
      );
      expect(
        DedupeEngine.evaluate(twoMinutesLaterNoRef, [first]).decision,
        DedupeDecision.ambiguousReview,
      );
    });
  });
}

