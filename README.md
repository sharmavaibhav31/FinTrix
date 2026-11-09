# FinTrix 2.0

A private, offline-first personal money manager for India built with Flutter.

## Core Principles
- **Private by construction:** Zero network calls, no accounts, no analytics, and no `INTERNET` permission in the Android manifest (`NFR-08`).
- **Safe-to-Spend:** Calculates how much you can safely spend today after unpaid bills, goal contributions, and reserved pockets (`FR-BUD-05`), with an explainable breakdown sheet.
- **Integer-paise precision:** All monetary values use integer paise (`Money`) with Indian lakh/crore formatting (`NFR-03`).
- **Honest offline capture:** Parses pasted or shared bank/UPI messages offline, deduplicates across sources, auto-posts high-confidence entries with undo, routes low-confidence or ambiguous items to a review inbox, and never stores OTPs or rejected messages.

## Features
- **Home:** Safe-to-Spend card with formula breakdown, hide-amounts toggle, capture inbox banner, upcoming bills, 5 recent entries, and Settings access.
- **Add:** 3-tap expense entry with custom numeric keypad, Expense/Income/Transfer toggle, last-used category/account defaults, date picker, and Undo snackbar.
- **Activity:** Day-grouped ledger with search, type/account/category/source filter chips, tap-to-edit, and swipe-to-delete with Undo (30-day soft-delete recovery).
- **Plan:** Cycle summary, `CustomPaint` daily spending chart with screen-reader summary, top categories, category budgets with 80%/100% alerts, and recurring bills with auto-matching.
- **Wealth:** Net worth (assets minus liabilities), accounts with balance reconciliation, pockets with runway calculator, savings goals, and manual holdings with value age.
- **Settings:** System/Light/Dark theme switching (loaded before `runApp`), hide-amounts toggle, budget cycle start day (1–31), capture raw-text opt-in, and debug-only Design System Gallery.

## Verification
```bash
bash scripts/check_release_manifest.sh
dart analyze --fatal-infos
flutter test
```
