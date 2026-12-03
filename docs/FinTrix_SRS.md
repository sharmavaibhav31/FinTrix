# FinTrix 2.0: Software Requirements Specification

Version 1.0, 3 December 2026. Platform: Android, Flutter, distributed as APK. Currency and market: India first.

Priority: **P0** needed to ship, **P1** needed for "finished product", **P2** later. IDs are stable; cite them in code reviews and tests.

## 1. Product

**One line:** a private, offline money manager that answers "how much can I safely spend today?" and fills itself in.

**What makes it different**
1. **Safe-to-Spend** after bills, goals and planned costs, not just a record of the past.
2. **Pockets and runway:** earmark money (a relocation bonus for 6 months of rent) and see whether it lasts.
3. **Honest capture:** shows where each entry came from, how sure the app is, and what may be missing.
4. **Private by construction:** no account, no server, no INTERNET permission.
5. **Explainable:** every number can be tapped to see how it was calculated.

These are design goals. Check them against current competitors before claiming they are unique.

**Users:** students and first-job earners; salaried households; freelancers with irregular income; seniors who need large text and simple screens.

**Modes (P1):** Simple (Home, Add, History, Budgets) and Full. Same data; switchable at any time.

**Out of scope:** moving money or initiating payments, lending, credit-score pulls, stock tips, live market prices, ads, analytics SDKs, cloud sync, multi-user sync, iOS, Account Aggregator (needs a regulated entity and a server).

**Removed from the current app:** Swadeshi Meter, Supabase login and register, AI Mentor (its answers are hard-coded), chat provider and floating chatbot, Literacy Hub demo, tips link list, drawer clutter, receipt OCR placeholder, cloud_firestore, flutter_dotenv, bundled .env, web and desktop targets.

## 2. Constraints and assumptions

- C1 All storage and computation on device. No backend.
- C2 No INTERNET permission in the release manifest.
- C3 There is no public UPI history API for this kind of app. Capture is inferred from SMS, notifications, statements and user input. **Completeness cannot be guaranteed** and the UI must never claim it.
- C4 Play Protect in India can block installation of internet-sideloaded APKs that declare READ_SMS, RECEIVE_SMS, notification listener or accessibility.
- C5 Android 13+ may also put SMS and notification access behind "restricted settings" for sideloaded apps.
- C6 Google's developer verification expands globally in 2027. Plan to register.
- C7 Ship two flavors: **core** (no sensitive permissions; always installable path) and **capture** (adds SMS and/or notification access). Same application ID, signing key and database.
- C8 Accessibility Service must not be used.

## 3. Functional requirements

### 3.1 Onboarding and profile
- FR-ONB-01 P0 Setup in under 2 minutes: name (optional), income type, amount, pay day, accounts, opening balances. Every step skippable.
- FR-ONB-02 P0 No sign-up. Optional app lock.
- FR-ONB-03 P1 Starting templates: Student, Intern/first job, Family, Freelancer, Retired. All values editable.
- FR-ONB-04 P0 Explain each permission before requesting it; declining keeps the app usable.
- FR-ONB-05 P1 Demo mode with sample data, clearly labelled, removable in one tap.

### 3.2 Accounts
- FR-ACC-01 P0 Types: bank, cash, wallet, UPI Lite, credit card, loan, investment.
- FR-ACC-02 P0 Balance derived from opening balance plus ledger.
- FR-ACC-03 P0 Transfers between own accounts are neither income nor expense.
- FR-ACC-04 P0 Reconcile: user enters real balance; difference becomes a visible adjustment.
- FR-ACC-05 P1 Credit cards: limit, statement day, due day, outstanding. Paying the bill is a transfer.
- FR-ACC-06 P1 Store only last 4 digits.

### 3.3 Transactions
- FR-TXN-01 P0 Types: expense, income, transfer, refund, adjustment.
- FR-TXN-02 P0 Fields: amount, date and time, account, category, payee, note, tags, method, source, reference number, status.
- FR-TXN-03 P0 Add an expense in 3 taps or fewer after the amount, with last-used defaults.
- FR-TXN-04 P0 Edit, delete, undo, duplicate. Deleted items recoverable for 30 days.
- FR-TXN-05 P0 Split one transaction across categories.
- FR-TXN-06 P1 Split with people: who owes whom, settle up, no accounts for the others.
- FR-TXN-07 P1 Refunds and reversals link to the original and reduce its category spend.
- FR-TXN-08 P1 Receipt photo attachment, stored privately. No OCR in v1.
- FR-TXN-09 P0 Search and filter by text, date, amount, account, category, tag, source.
- FR-TXN-10 P1 Bulk recategorise and delete.
- FR-TXN-11 P0 Home-screen quick-add widget: preset category buttons and a custom Add button. A tap opens a compact amount sheet with the category preselected; saving returns to the home screen.
- FR-TXN-12 P0 The widget shows no balances or amounts by default. Showing Safe-to-Spend is opt-in and respects hide-amounts.
- FR-TXN-13 P0 With app lock on, quick add may save a new entry without unlocking but never reveals existing data. The user can require unlock.
- FR-TXN-14 P0 Entries are marked source = widget, are saved once even on double tap, and appear in the app immediately. Works after reboot and with the app closed.
- FR-TXN-15 P1 User chooses the preset categories; light and dark widget layouts; app icon long-press shortcut.

### 3.4 Automatic UPI capture
- FR-CAP-01 P0 Parser is pure, offline and versioned: text in, structured candidate out (amount, direction, account tail, payee, reference, time, confidence).
- FR-CAP-02 P0 Share to FinTrix: shared payment text creates a draft. (No sensitive permission.)
- FR-CAP-03 P0 Paste a bank message to create a draft.
- FR-CAP-04 P0 Statement import: CSV and text PDF, with column mapping, preview and password prompt for protected files. Password not stored.
- FR-CAP-05 P1 (capture) SMS receive, plus optional one-time scan with a user-chosen date range.
- FR-CAP-06 P1 (capture) Notification listener limited to a user-approved list of apps.
- FR-CAP-07 P0 Deduplicate across all sources by reference number; otherwise by amount, direction, account and a time window. Ambiguous pairs go to review, never silently merged.
- FR-CAP-08 P0 Review inbox for low-confidence items; high-confidence items post automatically with undo.
- FR-CAP-09 P0 Ignore OTPs, promotions, payment requests, failed and pending payments, balance alerts and "will be debited" notices. Future debits may create a reminder.
- FR-CAP-10 P0 Never store OTPs or unrelated messages. Keep raw text of matched messages only if the user opts in.
- FR-CAP-11 P1 Merchant rules: "always put this payee in Food". Learned locally.
- FR-CAP-12 P1 Capture health: last capture time, permission state, accounts with no recent activity, battery-restriction warning.
- FR-CAP-13 P1 Unparsed financial messages can be taught by marking amount and payee. Export of samples is manual and redacted.
- FR-CAP-14 P0 If capture is unavailable, say why and offer import or manual entry.

### 3.5 Income and salary
- FR-INC-01 P0 Salary or stipend with pay day; irregular income; one-time bonus.
- FR-INC-02 P0 Budget cycle starts on pay day or the 1st, user's choice.
- FR-INC-03 P1 Salary breakdown: gross, deductions (tax, PF, other), in hand. User-entered; no tax computation promises.
- FR-INC-04 P0 On income arrival, propose an allocation (needs, savings, wants, irregular) the user confirms.
- FR-INC-05 P1 Late or short pay recalculates Safe-to-Spend and says so.

### 3.6 Budgets, pockets, Safe-to-Spend
- FR-BUD-01 P0 Category budgets by amount or percentage; custom categories and subcategories.
- FR-BUD-02 P0 Methods: percentage split, envelope, simple monthly cap.
- FR-BUD-03 P0 Alerts at configurable thresholds (default 80% and 100%), once each per cycle.
- FR-BUD-04 P1 Per-category rollover on or off.
- FR-BUD-05 P0 Safe-to-Spend today = max(0, spendable balance - unpaid bills due this cycle - remaining goal contributions - reserved pockets) / days left including today. Show the breakdown. If negative before clamping, show the shortfall.
- FR-BUD-06 P1 Pockets: virtual earmarks of real balances. Total reserved cannot silently exceed the balance.
- FR-BUD-07 P1 Runway: given a pocket and its monthly draw, show months covered, shortfall and top-up needed. Example: 60,000 bonus, 11,000 deposit, 12,000 monthly rent and charges, 6 months = 49,000 available, 23,000 short, about 3,833 a month.
- FR-BUD-08 P1 Irregular-cost fund (sinking fund) for annual fees, travel, festivals.
- FR-BUD-09 P2 "Can I afford this?": effect on Safe-to-Spend and goals before buying.

### 3.7 Bills, subscriptions, debts
- FR-BIL-01 P0 Recurring items with flexible schedules and reminders.
- FR-BIL-02 P0 A matching transaction marks the bill paid; no double counting.
- FR-BIL-03 P1 Detect likely subscriptions and price increases; user confirms.
- FR-BIL-04 P1 Loans and EMIs: principal, rate, tenure, schedule, prepayment effect.
- FR-BIL-05 P1 Money lent and borrowed with due dates and share-sheet reminders.
- FR-BIL-06 P1 Money calendar showing income, bills and projected balance.

### 3.8 Savings, goals, investments
- FR-SAV-01 P0 Goals with target, date, priority and required monthly amount.
- FR-SAV-02 P1 Emergency fund in months of essential spend.
- FR-INV-01 P1 Manual holdings: FD, RD, PPF, EPF, NPS, mutual fund/SIP, stocks, gold, other. Invested amount, current value, as-of date.
- FR-INV-02 P1 FD/RD maturity estimate with stated formula and reminder.
- FR-INV-03 P1 Net worth = assets - liabilities, with history. Stale values are marked with their age.
- FR-INV-04 P0 No product recommendations or return promises.

### 3.9 Insights and reports
- FR-REP-01 P0 Cycle summary: income, spend, saved, savings rate, top categories, comparison with last cycle.
- FR-REP-02 P1 Rule-based insights, each with its evidence. Show none when data is thin.
- FR-REP-03 P1 Forecast end-of-cycle balance as a range, only after 2 full cycles.
- FR-REP-04 P1 Monthly review: a short guided recap with one suggested change.
- FR-REP-05 P1 Export CSV and PDF for a chosen range. Indian financial year (Apr to Mar) supported.
- FR-REP-06 P2 Tax-record tags and export. No tax advice.

### 3.10 Security, backup, settings
- FR-SEC-01 P0 Biometric or PIN lock with auto-lock timeout.
- FR-SEC-02 P0 Hide-amounts toggle; block screenshots and recents preview (user can allow).
- FR-SEC-03 P0 Encrypted backup file with passphrase to a user-chosen location; restore with preview, validation and automatic pre-restore snapshot.
- FR-SEC-04 P1 Backup reminders; scheduled local backup to a chosen folder.
- FR-SEC-05 P0 Delete all data with typed confirmation.
- FR-SEC-06 P0 Settings: theme, mode, currency format, number system (lakh/crore), cycle start, notifications, capture sources.
- FR-SEC-07 P2 English, Hindi, Kannada; all strings externalised from day one (P0).
- FR-SEC-08 P1 In-app version and changelog. Updates are installed manually.

## 4. Non-functional requirements

| ID | Requirement |
|---|---|
| NFR-01 | Cold start under 2 s on a 4 GB mid-range phone, release build |
| NFR-02 | 60 fps scrolling and search under 300 ms with 50,000 transactions |
| NFR-03 | Money stored as integer paise. No floating point in calculations |
| NFR-04 | Database encrypted at rest; key held in Android Keystore |
| NFR-05 | Writes are transactional; killing the app never leaves partial data |
| NFR-06 | Versioned schema migrations, each tested; never destructive |
| NFR-07 | No financial data in logs or notification lock-screen text |
| NFR-08 | No network calls; CI fails if the release manifest has INTERNET |
| NFR-09 | WCAG AA contrast, 48 dp targets, screen-reader labels, usable at 200% font size |
| NFR-10 | Colour is never the only signal |
| NFR-11 | No polling; capture is event-driven |
| NFR-12 | Release APK per ABI, target under 35 MB |
| NFR-13 | Unit coverage 90%+ for money, budget, parser and dedupe logic |
| NFR-14 | minSdk 26 proposed; target current stable SDK |
| NFR-15 | Exported CSV neutralises cells starting with = + - @ |

## 5. Edge cases (each needs a test)

**Money:** zero, negative, very large, paise rounding; split remainders add exactly; percentages not totalling 100; no income; overspent budget.
**Dates:** pay day 29 to 31 in short months; leap year; weekends; timezone or clock change; transaction at midnight on cycle start; back-dated and future entries.
**Capture:** same payment from SMS, notification and statement; two real identical payments minutes apart; reversal days later; failed but debited; credit card spend then bill payment; self-transfer seen as debit and credit; UPI Lite payments with no individual SMS; dual SIM; changed bank message format; look-alike scam SMS; collect request; multi-part SMS; regional language; phone off or app force-stopped.
**Data:** corrupt or wrong-passphrase backup; backup from a newer version; storage full; duplicate import; huge or password-protected PDF; scanned PDF (reject with reason); deleting a category or account that has history (reassign or archive).
**Device:** permission revoked; biometric removed; reboot; aggressive battery management; app killed mid-restore.
**Migration:** existing SharedPreferences keys expenses, monthly_budget, notifications, dark_mode_enabled, currency_code; lowercase category values such as food and transportation; empty or malformed JSON.

## 6. Data and architecture

- Layers: presentation, domain (pure Dart), data. Feature-first folders. Domain has no Flutter imports.
- Database: SQLite through Drift with SQLCipher. State: Riverpod. Verify each package is maintained and compatible before adding.
- Entities: account, transaction, split, category, payee, rule, budget, pocket, goal, recurring_item, debt, holding, valuation, capture_event, attachment, setting.
- capture_event is separate from transaction: it records source, parser version, confidence and dedupe key.
- Indices on date, account, category, reference number.

## 7. UI and design system

**Direction:** a private bank statement, calm and typographic. One accent. Numbers are the hero.

| Token | Light | Dark |
|---|---|---|
| background | #F6F3EC | #0E1112 |
| surface | #FFFDF8 | #171B1D |
| text | #16191A | #F1EDE4 |
| muted text | #5C6360 | #A3ABA7 |
| accent (emerald) | #12513F | #6FC2A4 |
| highlight (brass, decorative only) | #A8874A | #CBB07A |
| negative | #9B3030 | #E58B84 |

- Radius: 12 controls, 20 cards, 28 sheets, full pill for chips. No square corners.
- Spacing on a 4/8 grid. Hairline borders; very soft shadows.
- Type, bundled offline: a restrained serif for headline numbers (for example Fraunces), a clean sans for UI (for example Inter), tabular figures for amounts. Check the rupee sign renders.
- Icons: one family only (Phosphor or Lucide), one stroke weight. No emojis, no mixed sets.
- Merchants and banks: monogram tiles. Do not ship third-party logos without permission.
- Logo and launcher icon: one custom vector mark, adaptive and monochrome versions.
- Motion: 150 to 300 ms, purposeful, honours reduced motion.
- Avoid: purple-blue gradients, glassmorphism, grids of identical stat cards, decorative charts, cheerful filler copy.
- Navigation: Home, Activity, centre Add, Plan, Wealth. Settings from Home.
- Home, in order: Safe-to-Spend, capture inbox (if any), upcoming bills, pocket and goal progress, recent activity.
- Every screen designs empty, loading, error and permission-denied states.

## 8. Release acceptance

1. All P0 requirements pass their tests; P1 for the finished-product release.
2. Core APK installs from a normal download on at least 3 phones from different makers.
3. Capture APK installation and permission behaviour tested and documented on the same phones.
4. Parser: on a real, redacted message set from at least 5 banks, no OTP or failed payment is ever posted; auto-posted precision at least 99%. Report recall honestly.
5. Backup, uninstall, reinstall, restore returns identical totals.
6. Upgrade from the previous build keeps data.
7. Signed with a private release key, backed up in two places.
