# FinTrix 2.0 Implementation Status

Updated: 2026-11-09

| ID | Priority | Requirement | Status | Notes |
|---|---|---|---|---|
| FR-ONB-01 | P0 | Setup in under 2 minutes, skippable steps | Done | 3-step skippable onboarding in `OnboardingScreen` |
| FR-ONB-02 | P0 | No sign-up | Done | Local-only; no auth or network calls |
| FR-ACC-01 | P0 | Account types (bank, cash, wallet, UPI Lite, card, loan, investment) | Done | `AccountType` enum + Add Account dialog |
| FR-ACC-02 | P0 | Balance derived from opening balance + ledger | Done | `AccountBalanceCalculator.balanceForAccount` |
| FR-ACC-03 | P0 | Self-transfers neutral | Done | `TransactionType.transfer` |
| FR-ACC-04 | P0 | Reconcile to real balance (higher or lower) | Done | Signed `TransactionType.adjustment` + `reconcileDelta` |
| FR-ACC-06 | P1 | Store only last 4 digits | Done | `Account.last4Digits` |
| FR-TXN-01 | P0 | Types: expense, income, transfer, refund, adjustment | Done | `TransactionType` |
| FR-TXN-02 | P0 | Transaction fields | Done | `LedgerTransaction` |
| FR-TXN-03 | P0 | Add expense in <= 3 taps after amount | Done | Last-used defaults + custom keypad |
| FR-TXN-04 | P0 | Edit, delete, undo; 30-day recovery | Done | Soft delete with `deletedAt` + Undo snackbar |
| FR-TXN-05 | P0 | Split across categories | Partly done | Domain `CategorySplit` ready; multi-split UI pending |
| FR-TXN-09 | P0 | Search and filter | Done | `ActivityScreen` search + type/account/category/source chips |
| FR-TXN-11 | P0 | Home-screen quick-add widget | Not started | Deferred until after core app |
| FR-CAP-01 | P0 | Pure offline versioned parser | Done | `UpiParser` v2.0.0 |
| FR-CAP-02 | P0 | Share to FinTrix | Done | `ACTION_SEND` `text/plain` intent filter + `CaptureInboxScreen` |
| FR-CAP-03 | P0 | Paste bank message | Done | `CaptureInboxScreen` draft preview + rejection reasons |
| FR-CAP-04 | P0 | Statement import (CSV/PDF) | Not started | Deferred |
| FR-CAP-07 | P0 | Deduplicate across all sources | Done | `DedupeEngine` wired in `FintrixState.processCapturedText` |
| FR-CAP-08 | P0 | Review inbox + high-confidence auto-post with undo | Done | `CaptureInboxScreen` + `autoPostConfidenceThreshold = 0.85` |
| FR-CAP-09 | P0 | Ignore OTPs, promos, requests, failed, balance alerts | Done | `ParseRejectionReason` |
| FR-CAP-10 | P0 | Never store OTPs or unrelated text | Done | Raw text off by default (`keepRawCaptureText`) |
| FR-INC-01 | P0 | Income profile & pay day | Done | Onboarding + Settings |
| FR-INC-02 | P0 | Budget cycle starts on pay day (1-31) | Done | `CycleDateCalculator` + Settings |
| FR-BUD-01 | P0 | Category budgets by cap or percentage | Done | `PlanScreen` + `CategoryBudget` |
| FR-BUD-03 | P0 | Alerts at 80% and 100% once per cycle | Done | `FintrixState.evaluateBudgetAlerts` |
| FR-BUD-05 | P0 | Safe-to-Spend today + breakdown + shortfall | Done | `SafeToSpendCalculator` + Home card & calculation sheet |
| FR-BUD-06 | P1 | Pockets | Done | `WealthScreen` |
| FR-BUD-07 | P1 | Runway calculator | Done | `RunwayCalculator` + `WealthScreen` |
| FR-BIL-01 | P0 | Recurring bills with due dates and reminders | Done | `PlanScreen` + `RecurringBill` |
| FR-BIL-02 | P0 | Matching transaction marks bill paid without double counting | Done | `FintrixState._autoMatchRecurringBill` |
| FR-SAV-01 | P0 | Savings goals with target date & monthly amount | Done | `SavingsGoal` + `WealthScreen` |
| FR-INV-01 | P1 | Manual holdings | Done | `Holding` + `WealthScreen` |
| FR-INV-03 | P1 | Net worth = assets - liabilities + value age | Done | `NetWorthSummary` + stale age indicator |
| FR-INV-04 | P0 | No recommendations or return promises | Done | Verified |
| FR-REP-01 | P0 | Cycle summary + comparison + CustomPaint chart | Done | `PlanScreen` |
| FR-REP-02 | P1 | Insights only when sufficient data | Done | Hidden when data is thin |
| FR-SEC-01 | P0 | Biometric / PIN app lock | Not started | Deferred until after core app |
| FR-SEC-02 | P0 | Hide-amounts toggle | Done | Home app bar + Settings |
| FR-SEC-03 | P0 | Encrypted backup / restore | Not started | Deferred until after core app |
| FR-SEC-06 | P0 | Settings (theme, hide amounts, cycle start day) | Done | `SettingsScreen` + `SettingsStore` |
| FR-SEC-07 | P0 | All strings externalized | Done | `AppStrings` |
| FR-SEC-08 | P1 | In-app version + offline statement | Done | Settings About section |
| NFR-03 | P0 | Integer paise arithmetic | Done | `Money` |
| NFR-04 | P0 | SQLCipher encryption at rest | Not started | `LedgerRepository` interface ready for Drift + SQLCipher swap |
| NFR-05 | P0 | Transactional writes | Done | `LocalLedgerRepository.runInTransaction` + atomic temp-file rename |
| NFR-08 | P0 | No INTERNET permission | Done | Verified by `scripts/check_release_manifest.sh` |
| NFR-09 | P0 | WCAG AA contrast, 48dp targets, screen-reader labels | Done | `design_tokens_contrast_test.dart` + `Semantics` |
| NFR-10 | P0 | Colour is never the only signal | Done | Signs, icons, and text labels everywhere |

