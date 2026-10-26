# Building FinTrix 2.0 with Antigravity

## Before the first prompt
1. Put `FinTrix_SRS.md` in `docs/` in the repo. Commit the current code, then work on a new branch.
2. **Signing:** the release build currently uses the debug key. Create a private release keystore, keep it out of git and back it up. Android will not update an app signed with a different key, so anyone with the old build must uninstall, which deletes their data. If real users have data, ship an export in an update signed with the OLD key first.
3. **Secrets:** `.env` is listed as an asset, so it is packaged inside every APK. It holds your Supabase URL and anon key. If you have shared an APK, check row-level security or delete the Supabase project.
4. Collect real bank and UPI messages from your own phone and consenting friends. Redact names, numbers and references. The parser is only as good as this set.

## Problems already in the code
- Main manifest has no INTERNET permission, only debug and profile do, so release login would fail. (2.0 removes the network anyway.)
- In the manifest, `android:enableOnBackInvokedCallback` sits outside the `<application>` tag.
- All data is one JSON string in SharedPreferences; amounts are doubles.
- Default currency is USD while the add screen shows the rupee sign.
- Stored category values are the lowercase enum names; migration must read them.
- No tests.

## Rules prompt (save as the project's agent rules)
```
You are working on FinTrix 2.0, an offline Android Flutter app. docs/FinTrix_SRS.md is the source of truth.
Rules:
- Work on one phase only. First give a plan listing files and requirement IDs, then wait for my approval.
- No network calls, backend, analytics or INTERNET permission.
- Money is integer paise. Domain logic is pure Dart with tests written alongside.
- Never change the database schema without a migration and a migration test.
- No emojis, no hard-coded colours, sizes or strings in widgets; use design tokens and localisation.
- Before adding a package, state why, its licence and its last release.
- Do not invent platform behaviour. If unsure, say so and propose a test on a real device.
- Never log or commit financial data, keys or keystores.
- At the end: run flutter analyze and flutter test, paste the real results, list requirement IDs done, not done, and what I must test by hand. Then stop.
```

## Phase prompts (one at a time)

**Phase 0: Prove capture can work** (do this first; it can change the plan)
```
Read the SRS sections 2 and 3.4. In a separate throwaway project, build two minimal APKs: one declaring RECEIVE_SMS, one using a notification listener. Each only shows what it received, on screen. Give me a manual test script: install from a browser download and a messaging app on real phones, record Play Protect blocks, restricted-settings steps, and delivery with the app closed and after reboot. Include a results table. Do not suggest disabling Play Protect.
```
Decide from the results: SMS, notifications, both, or import and share only.

**Phase 1: Foundation**
```
Audit the current code and list what to keep, rewrite and delete against SRS section 1. After approval: remove the listed features and dependencies, drop non-Android targets, fix the manifest, set up core and capture flavors, feature-first structure, Riverpod, release signing from an untracked properties file, and a CI check that fails if the release manifest contains INTERNET.
```

**Phase 2: Data**
```
Implement SRS section 6 with encrypted Drift. Build the money type, cycle date logic and a one-time migration from SharedPreferences (keys in section 5). The migration must be repeatable, verify counts and totals, and keep the old data until verified. Show me the schema before coding.
```

**Phase 3: Design system**
```
Implement SRS section 7 as theme tokens and reusable components, light and dark. Build one gallery screen showing every component and state. Check contrast for every text and background pair and report failures. No feature screens yet.
```
Review the gallery on your phone before continuing. This decides how premium the app feels.

**Phase 4: Core ledger** (FR-ONB, FR-ACC, FR-TXN, FR-INC)
```
Implement the P0 items in FR-ONB, FR-ACC, FR-TXN and FR-INC using only design-system components. One section at a time, pausing after each.
```

**Phase 4b: Quick-add widget** (FR-TXN-11 to 15)
```
Implement FR-TXN-11 to FR-TXN-14. First propose the approach (native Android widget with Glance or RemoteViews, or a maintained Flutter bridge) and how the quick-add sheet writes to the encrypted database safely. Wait for approval. Widget code must not read or cache financial data unless the user opted in. Test: app closed, after reboot, double tap, app lock on, large font, light and dark. Give me a manual test checklist for a real phone.
```

**Phase 5: Planning** (FR-BUD, FR-BIL)
```
Implement FR-BUD and FR-BIL, P0 then P1. Write tests for Safe-to-Spend and runway first, including the worked example in FR-BUD-07 and the date edge cases.
```

**Phase 6: Capture** (FR-CAP)
```
Build the parser and dedupe engine test-first using the redacted samples in test/fixtures. Then share, paste and import. Then only the live sources that passed Phase 0, in the capture flavor. Report precision and recall on a held-out set I keep separate.
```

**Phase 7: Wealth and insights** (FR-SAV, FR-INV, FR-REP)

**Phase 8: Security and backup** (FR-SEC)
```
Implement FR-SEC. Include tests for wrong passphrase, corrupt file, newer version and interrupted restore.
```

**Phase 9: Hardening**
```
Verify every NFR and every edge case in section 5. Give a table: ID, how verified, evidence, pass or fail. Do not mark anything passed without evidence. Then prepare signed per-ABI release APKs and a changelog.
```

## Review after every phase
- Install on a real phone and use it, not just the emulator.
- Check totals by hand against 10 known transactions.
- Turn on airplane mode and large fonts.
- Commit only when you can explain what changed.

## Distribution
- Share the **core** APK by default. Offer the capture APK only after Phase 0 shows how it installs.
- Developer verification reaches all certified devices in 2027. The free limited account covers only 20 devices; wider sharing needs full verification.
