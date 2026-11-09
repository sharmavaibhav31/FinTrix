import 'package:expense_manager/core/data/local_ledger_repository.dart';
import 'package:expense_manager/core/domain/ledger_entities.dart';
import 'package:expense_manager/core/domain/money.dart';
import 'package:expense_manager/core/domain/plan_entities.dart';
import 'package:expense_manager/core/l10n/app_strings.dart';
import 'package:expense_manager/core/settings/settings_store.dart';
import 'package:expense_manager/core/state/fintrix_state.dart';
import 'package:expense_manager/features/capture/domain/dedupe_engine.dart';
import 'package:expense_manager/features/capture/domain/upi_parser.dart';
import 'package:expense_manager/features/capture/presentation/capture_inbox_screen.dart';
import 'package:expense_manager/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('FinTrix 2.0 Widget & Flow Tests (Prompts 3-6)', () {
    testWidgets(
      'add expense, verify Safe-to-Spend updates, edit and delete in Activity',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'fintrix_onboarding_done': true,
        });
        final prefs = await SharedPreferences.getInstance();
        final repo = LocalLedgerRepository.inMemory();
        await repo.initialize();
        final bank = (await repo.getAccounts())
            .firstWhere((a) => a.id == 'acc_bank_primary');
        await repo.saveAccount(
          bank.copyWith(openingBalance: const Money.fromRupees(30000)),
        );

        final app = await FinTrixApp.forTesting(
          prefs: prefs,
          repository: repo,
          nowProvider: () => DateTime(2026, 11, 1),
        );

        await tester.pumpWidget(app);
        await tester.pumpAndSettle();

        // 30,000 / 30 days = 1,000/day
        expect(find.text('₹1,000'), findsOneWidget);

        // Switch to Add tab
        await tester.tap(find.text(AppStrings.navAdd));
        await tester.pumpAndSettle();

        // Enter 3000 via numeric keypad
        await tester.tap(find.byKey(const Key('keypad_3')));
        await tester.tap(find.byKey(const Key('keypad_0')));
        await tester.tap(find.byKey(const Key('keypad_0')));
        await tester.tap(find.byKey(const Key('keypad_0')));
        await tester.pump();

        await tester.tap(find.byKey(const Key('save_transaction_button')));
        await tester.pumpAndSettle();
        ScaffoldMessenger.of(
          tester.element(find.byType(FinTrixShell)),
        ).hideCurrentSnackBar();
        await tester.pumpAndSettle();

        expect(app.state.transactions, hasLength(1));

        // Switch to Home and verify Safe-to-Spend dropped: 27,000 / 30 = 900
        await tester.tap(find.text(AppStrings.navHome));
        await tester.pumpAndSettle();
        expect(find.text('₹900'), findsOneWidget);

        // Switch to Activity, tap to edit
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(AppStrings.navActivity),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('-₹3,000'), findsOneWidget);

        await tester.tap(find.text('-₹3,000'));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.editEntryTitle), findsOneWidget);

        // Change 3000 -> 1500 on the pushed edit route (.last)
        await tester.tap(find.byKey(const Key('keypad_⌫')).last);
        await tester.tap(find.byKey(const Key('keypad_⌫')).last);
        await tester.tap(find.byKey(const Key('keypad_⌫')).last);
        await tester.tap(find.byKey(const Key('keypad_⌫')).last);
        await tester.tap(find.byKey(const Key('keypad_1')).last);
        await tester.tap(find.byKey(const Key('keypad_5')).last);
        await tester.tap(find.byKey(const Key('keypad_0')).last);
        await tester.tap(find.byKey(const Key('keypad_0')).last);
        await tester.tap(find.byKey(const Key('save_transaction_button')).last);
        await tester.pumpAndSettle();

        expect(app.state.transactions.first.amount, const Money.fromRupees(1500));

        // Swipe to delete
        await tester.drag(find.byType(Dismissible).first, const Offset(-500, 0));
        await tester.pumpAndSettle();
        expect(app.state.transactions, isEmpty);
      },
    );

    test('budget alerts fire once each at 80% and 100%, and bills auto-match',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final settings = await SettingsStore.load(prefs);
      final repo = LocalLedgerRepository.inMemory();
      await repo.initialize();

      final state = FintrixState(
        repository: repo,
        settingsStore: settings,
        nowProvider: () => DateTime(2026, 11, 8),
      );
      await state.load();

      await state.saveBudget(
        const CategoryBudget(
          id: 'b_food',
          categoryId: 'cat_food',
          monthlyCap: Money.fromRupees(1000),
        ),
      );
      await state.saveRecurringBill(
        const RecurringBill(
          id: 'bill_wifi',
          name: 'Airtel Fiber',
          amount: Money.fromRupees(999),
          dueDay: 10,
          accountId: 'acc_bank_primary',
          categoryId: 'cat_bills',
        ),
      );

      expect(state.unpaidBillsTotalThisCycle, const Money.fromRupees(999));

      // Spend 800 in Food -> 80% alert fires once
      await state.addTransaction(
        type: TransactionType.expense,
        amount: const Money.fromRupees(800),
        timestamp: DateTime(2026, 11, 8),
        accountId: 'acc_bank_primary',
        categoryId: 'cat_food',
      );
      final alerts1 = await state.evaluateBudgetAlerts();
      expect(alerts1, hasLength(1));
      expect(alerts1.first, contains('80%'));

      // Re-evaluating does not fire 80% again
      expect(await state.evaluateBudgetAlerts(), isEmpty);

      // Spend 200 more -> 100% alert fires once
      await state.addTransaction(
        type: TransactionType.expense,
        amount: const Money.fromRupees(200),
        timestamp: DateTime(2026, 11, 8),
        accountId: 'acc_bank_primary',
        categoryId: 'cat_food',
      );
      final alerts2 = await state.evaluateBudgetAlerts();
      expect(alerts2, hasLength(1));
      expect(alerts2.first, contains('100%'));

      // Paying Airtel Fiber 999 marks bill paid automatically
      await state.addTransaction(
        type: TransactionType.expense,
        amount: const Money.fromRupees(999),
        timestamp: DateTime(2026, 11, 9),
        accountId: 'acc_bank_primary',
        categoryId: 'cat_bills',
        payee: 'Airtel Fiber',
      );
      expect(state.unpaidBillsThisCycle, isEmpty);
    });

    testWidgets(
      'capture flow auto-posts high confidence, queues ambiguous, never stores OTPs',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final settings = await SettingsStore.load(prefs);
        final repo = LocalLedgerRepository.inMemory();
        await repo.initialize();

        final state = FintrixState(
          repository: repo,
          settingsStore: settings,
          nowProvider: () => DateTime(2026, 11, 9, 10, 0),
        );
        await state.load();

        // 1. OTP is rejected and never stored
        final otpRes = await state.processCapturedText(
          '482910 is your OTP for Rs.500 txn. Do not share.',
          source: CaptureSource.paste,
        );
        expect(otpRes.parseOutcome.isMatched, isFalse);
        expect(otpRes.parseOutcome.rejectionReason, ParseRejectionReason.otp);
        expect(state.captureEvents, isEmpty);
        expect(state.transactions, isEmpty);

        // 2. High-confidence SMS auto-posts
        final sms1 = await state.processCapturedText(
          'Rs.450.00 debited from A/c XX4210 on 09-11-26 to Swiggy. UPI Ref No 630512349876.',
          source: CaptureSource.paste,
        );
        expect(sms1.autoPostedTransaction, isNotNull);
        expect(state.transactions, hasLength(1));

        // 3. Same amount within 15 min without ref -> ambiguousReview
        final sms2 = await state.processCapturedText(
          'Rs.450.00 debited from A/c XX4210 to Swiggy.',
          source: CaptureSource.share,
        );
        expect(sms2.dedupeDecision, DedupeDecision.ambiguousReview);
        expect(state.pendingCaptureEvents, hasLength(1));

        // Render CaptureInboxScreen and confirm the pending item
        await tester.pumpWidget(
          MaterialApp(home: CaptureInboxScreen(state: state)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Confirm & Post'), findsOneWidget);
        await tester.tap(find.text('Confirm & Post'));
        await tester.pumpAndSettle();
        expect(state.pendingCaptureEvents, isEmpty);
        expect(state.transactions, hasLength(2));
      },
    );
  });
}
