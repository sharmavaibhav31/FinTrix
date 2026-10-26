import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:expense_manager/widgets/app_drawer.dart';
import 'package:expense_manager/screens/tabs/dashboard_tab.dart';
import 'package:expense_manager/screens/tabs/history_tab.dart';
import 'package:expense_manager/screens/tabs/tips_tab.dart';
import 'package:expense_manager/screens/ai_mentor_screen.dart';
import 'package:expense_manager/widgets/custom_bottom_navigation.dart';
import 'package:expense_manager/widgets/add_expense_button.dart';
import 'package:expense_manager/controllers/notification_controller.dart';
import 'package:expense_manager/controllers/expense_controller.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _tabs = [
    const DashboardTab(),
    const HistoryTab(),
    const AIMentorScreen(),
    const TipsTab(),
  ];

  final List<String> _tabTitles = [
    'Dashboard',
    'Transactions',
    'AI Mentor',
    'Learn',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkBudgetAlerts();
    });
  }

  void _checkBudgetAlerts() {
    final expenseController = Provider.of<ExpenseController>(context, listen: false);
    final notificationController = Provider.of<NotificationController>(context, listen: false);
    notificationController.checkBudgetAlerts(expenseController.expenses);
  }

  bool _shouldShowFAB() {
    return _currentIndex == 0 || _currentIndex == 1;
  }

  @override
  Widget build(BuildContext context) {
    final isWeb = MediaQuery.of(context).size.width > 900;
    
    return Scaffold(
      appBar: isWeb ? null : AppBar(
        title: Text(_tabTitles[_currentIndex]),
        centerTitle: true,
        actions: [
          _buildNotificationAction(),
        ],
      ),
      drawer: isWeb ? null : const AppDrawer(),
      body: Row(
        children: [
          if (isWeb)
            NavigationRail(
              extended: MediaQuery.of(context).size.width > 1200,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: Text('Dashboard'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(Icons.history),
                  label: Text('Transactions'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.psychology_outlined),
                  selectedIcon: Icon(Icons.psychology),
                  label: Text('AI Mentor'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.lightbulb_outline),
                  selectedIcon: Icon(Icons.lightbulb),
                  label: Text('Learn'),
                ),
              ],
              selectedIndex: _currentIndex,
              onDestinationSelected: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                         if (_shouldShowFAB()) const AddExpenseButton(),
                         const SizedBox(height: 16),
                         IconButton(
                           icon: const Icon(Icons.settings_outlined),
                           onPressed: () => Navigator.pushNamed(context, '/profile-settings'),
                         ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: Column(
              children: [
                if (isWeb)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                    child: Row(
                      children: [
                        Text(
                          _tabTitles[_currentIndex],
                          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        _buildNotificationAction(),
                        const SizedBox(width: 8),
                        IconButton(
                           icon: const Icon(Icons.logout),
                           onPressed: () async {
                              // Add logout logic if needed, or just navigate to settings
                              Navigator.pushNamed(context, '/profile-settings');
                           },
                         ),
                      ],
                    ),
                  ),
                Expanded(
                  child: IndexedStack(
                    index: _currentIndex,
                    children: _tabs,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: (!isWeb && _shouldShowFAB()) ? const AddExpenseButton() : null,
      bottomNavigationBar: isWeb ? null : CustomBottomNavigation(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    );
  }

  Widget _buildNotificationAction() {
    return Consumer<NotificationController>(
      builder: (context, notificationController, child) {
        return Stack(
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () {
                Navigator.pushNamed(context, '/notifications');
              },
            ),
            if (notificationController.unreadCount > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Text(
                    '${notificationController.unreadCount}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
