import 'package:flutter/material.dart';
import 'core/l10n/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/design_gallery_screen.dart';
import 'core/widgets/fintrix_components.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FinTrixApp());
}

/// Root widget for FinTrix 2.0 (offline, private-by-construction).
class FinTrixApp extends StatelessWidget {
  const FinTrixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const FinTrixShell(),
    );
  }
}

/// Five-destination navigation shell (SRS Section 7: Home, Activity, Add, Plan, Wealth).
class FinTrixShell extends StatefulWidget {
  const FinTrixShell({super.key});

  @override
  State<FinTrixShell> createState() => _FinTrixShellState();
}

class _FinTrixShellState extends State<FinTrixShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final pages = [
      const _PlaceholderTab(
        icon: Icons.account_balance_wallet_outlined,
        title: AppStrings.safeToSpendToday,
        body: AppStrings.emptyActivityBody,
      ),
      const _PlaceholderTab(
        icon: Icons.receipt_long_outlined,
        title: AppStrings.emptyActivityTitle,
        body: AppStrings.emptyActivityBody,
      ),
      const _PlaceholderTab(
        icon: Icons.add_circle_outline,
        title: AppStrings.addTransaction,
        body: AppStrings.pasteMessage,
      ),
      const _PlaceholderTab(
        icon: Icons.calendar_today_outlined,
        title: AppStrings.emptyBillsTitle,
        body: AppStrings.emptyBillsBody,
      ),
      const DesignGalleryScreen(),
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

class _PlaceholderTab extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _PlaceholderTab({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: EmptyStateView(icon: icon, title: title, body: body),
        ),
      ),
    );
  }
}
