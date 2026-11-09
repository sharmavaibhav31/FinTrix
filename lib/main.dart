import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/data/legacy_migration_runner.dart';
import 'core/data/local_ledger_repository.dart';
import 'core/domain/repositories.dart';
import 'core/l10n/app_strings.dart';
import 'core/settings/settings_store.dart';
import 'core/state/fintrix_state.dart';
import 'core/theme/app_theme.dart';
import 'features/capture/presentation/capture_inbox_screen.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/plan/presentation/plan_screen.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'features/transactions/presentation/activity_screen.dart';
import 'features/transactions/presentation/add_transaction_screen.dart';
import 'features/wealth/presentation/wealth_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final settingsStore = await SettingsStore.load(prefs);
  final docsDir = await getApplicationDocumentsDirectory();
  final repository = LocalLedgerRepository.file(docsDir);
  await repository.initialize();
  await LegacyMigrationRunner.runIfNeeded(
    prefs: prefs,
    repository: repository,
  );
  final state = FintrixState(
    repository: repository,
    settingsStore: settingsStore,
  );
  await state.load();
  runApp(FinTrixApp(settingsStore: settingsStore, state: state));
}

/// Root widget for FinTrix 2.0 (offline, private-by-construction).
class FinTrixApp extends StatefulWidget {
  final SettingsStore settingsStore;
  final FintrixState state;

  const FinTrixApp({
    super.key,
    required this.settingsStore,
    required this.state,
  });

  /// Convenience constructor for tests using an in-memory [LedgerRepository].
  static Future<FinTrixApp> forTesting({
    required SharedPreferences prefs,
    LedgerRepository? repository,
    DateTime Function()? nowProvider,
  }) async {
    final settingsStore = await SettingsStore.load(prefs);
    final repo = repository ?? LocalLedgerRepository.inMemory();
    await repo.initialize();
    await LegacyMigrationRunner.runIfNeeded(prefs: prefs, repository: repo);
    final state = FintrixState(
      repository: repo,
      settingsStore: settingsStore,
      nowProvider: nowProvider,
    );
    await state.load();
    return FinTrixApp(settingsStore: settingsStore, state: state);
  }

  @override
  State<FinTrixApp> createState() => _FinTrixAppState();
}

class _FinTrixAppState extends State<FinTrixApp> {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settingsStore,
      builder: (context, _) {
        return MaterialApp(
          title: AppStrings.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: widget.settingsStore.themeMode,
          home: widget.settingsStore.onboardingDone
              ? FinTrixShell(state: widget.state)
              : OnboardingScreen(
                  state: widget.state,
                  onFinished: () => setState(() {}),
                ),
        );
      },
    );
  }
}

/// Five-destination navigation shell (SRS Section 7: Home, Activity, Add, Plan, Wealth).
class FinTrixShell extends StatefulWidget {
  final FintrixState state;

  const FinTrixShell({super.key, required this.state});

  @override
  State<FinTrixShell> createState() => _FinTrixShellState();
}

class _FinTrixShellState extends State<FinTrixShell> {
  int _index = 0;

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(
          settingsStore: widget.state.settingsStore,
          state: widget.state,
        ),
      ),
    );
  }

  void _openCaptureInbox() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CaptureInboxScreen(state: widget.state),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final pages = [
      HomeScreen(
        state: widget.state,
        onOpenSettings: _openSettings,
        onOpenAdd: () => setState(() => _index = 2),
        onOpenActivity: () => setState(() => _index = 1),
        onOpenPlan: () => setState(() => _index = 3),
        onOpenCaptureInbox: _openCaptureInbox,
      ),
      ActivityScreen(
        state: widget.state,
        onOpenAdd: () => setState(() => _index = 2),
      ),
      AddTransactionScreen(
        state: widget.state,
        onOpenPasteMessage: _openCaptureInbox,
      ),
      PlanScreen(state: widget.state),
      WealthScreen(state: widget.state),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        backgroundColor: tokens.surface,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: AppStrings.navHome,
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt),
            label: AppStrings.navActivity,
          ),
          NavigationDestination(
            icon: Icon(Icons.add_circle_outline),
            selectedIcon: Icon(Icons.add_circle),
            label: AppStrings.navAdd,
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: AppStrings.navPlan,
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings),
            label: AppStrings.navWealth,
          ),
        ],
      ),
    );
  }
}
