import 'package:expense_manager/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:expense_manager/controllers/expense_controller.dart';
import 'package:expense_manager/models/expense_model.dart';
import 'package:expense_manager/widgets/expense_summary_card.dart';
import 'package:expense_manager/widgets/recent_transactions_card.dart';
import 'package:expense_manager/widgets/category_breakdown_chart.dart';
import 'package:expense_manager/widgets/spending_trend_chart.dart';
import 'package:expense_manager/utils/theme.dart';
import 'package:expense_manager/utils/storage_service.dart';
import 'package:expense_manager/controllers/notification_controller.dart';

class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  final StorageService _storageService = StorageService();
  final authService = AuthService();

  Future<double> _calculateFinancialHealthScore(
    List<Expense> recentExpenses,
    double monthlyBudget,
  ) async {
    if (recentExpenses.isEmpty) return 50.0;

    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final monthlyExpenses = recentExpenses
        .where((e) => e.date.isAfter(startOfMonth))
        .fold(0.0, (sum, e) => sum + e.amount);

    double score = 50.0;
    if (monthlyBudget > 0) {
      final budgetRatio = monthlyExpenses / monthlyBudget;
      if (budgetRatio <= 0.8) score += 20;
      else if (budgetRatio <= 1.0) score += 15;
      else if (budgetRatio <= 1.2) score += 5;
      else score -= 10;
    }

    final last7Days = now.subtract(const Duration(days: 7));
    final weeklyExpenses = recentExpenses
        .where((e) => e.date.isAfter(last7Days))
        .fold(0.0, (sum, e) => sum + e.amount);
    
    if (monthlyExpenses > 0) {
      final weeklyRatio = weeklyExpenses / (monthlyExpenses / 4.3);
      if (weeklyRatio >= 0.8 && weeklyRatio <= 1.2) score += 15;
      else if (weeklyRatio >= 0.6 && weeklyRatio <= 1.4) score += 10;
      else score += 5;
    }

    final categories = recentExpenses.map((e) => e.category).toSet().length;
    if (categories >= 5) score += 10;
    else if (categories >= 3) score += 5;

    final lastTransaction = recentExpenses.isNotEmpty 
        ? recentExpenses.first.date 
        : now.subtract(const Duration(days: 30));
    final daysSinceLastTransaction = now.difference(lastTransaction).inDays;
    
    if (daysSinceLastTransaction <= 3) score += 5;
    else if (daysSinceLastTransaction <= 7) score += 3;
    else if (daysSinceLastTransaction <= 14) score += 1;

    return score.clamp(0.0, 100.0);
  }

  String _getScoreDescription(double score) {
    if (score >= 90) return 'Excellent! You\'re managing finances very well.';
    if (score >= 80) return 'Great job! Your financial habits are strong.';
    if (score >= 70) return 'Good progress! Keep up the consistent spending.';
    if (score >= 60) return 'Fair. Consider setting a budget to improve.';
    if (score >= 50) return 'Room for improvement. Track expenses more regularly.';
    return 'Needs attention. Focus on budgeting and expense tracking.';
  }

  void _showScoreBreakdownDialog(BuildContext context, double score) {
    final scoreColor = score >= 80 ? AppColors.success : score >= 60 ? AppColors.warning : AppColors.error;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Financial Health Score Guide'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
               const Text('Your Score is calculated based on budget adherence, consistency, and tracking frequency.'),
               const SizedBox(height: 16),
               Text('Current Score: ${score.toStringAsFixed(0)}/100', style: TextStyle(color: scoreColor, fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _openSetBudgetSheet(BuildContext context) async {
    final existing = await _storageService.getSetting('monthly_budget', 0.0) as double;
    final controller = TextEditingController(text: existing == 0.0 ? '' : existing.toStringAsFixed(0));

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 24, right: 24, top: 24, bottom: MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: controller, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monthly Budget (₹)')),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () async {
                await _storageService.saveSetting('monthly_budget', double.tryParse(controller.text) ?? 0.0);
                Navigator.pop(ctx);
                setState(() {});
              },
              child: const Text('Save Budget'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final expenseController = Provider.of<ExpenseController>(context);
    final theme = Theme.of(context);
    final isWeb = MediaQuery.of(context).size.width > 900;

    final totalExpenses = expenseController.getTotalExpenses();
    final expensesByCategory = expenseController.getExpensesByCategory();
    final recentExpenses = expenseController.getRecentExpenses(days: 30);
    final dailyExpenses = expenseController.getDailyExpenses(days: 7);

    if (expenseController.isLoading) return const Center(child: CircularProgressIndicator());

    return SingleChildScrollView(
      padding: EdgeInsets.all(isWeb ? 24 : 16),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(theme),
              const SizedBox(height: 24),
              if (isWeb)
                _buildWebLayout(totalExpenses, recentExpenses, expensesByCategory, dailyExpenses, theme)
              else
                _buildMobileLayout(totalExpenses, recentExpenses, expensesByCategory, dailyExpenses, theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Row(
      children: [
        CircleAvatar(
          backgroundColor: theme.colorScheme.primary,
          radius: 28,
          child: Text(
            (authService.currentUsername())?.substring(0, 1).toUpperCase() ?? 'U',
            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hello, ${authService.currentUsername() ?? "User"} 👋', style: theme.textTheme.headlineMedium),
            Text('Here is what\'s happening with your money.', style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          ],
        ),
      ],
    );
  }

  Widget _buildWebLayout(double total, List<Expense> recent, Map<ExpenseCategory, double> categories, Map<String, double> daily, ThemeData theme) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  FutureBuilder<dynamic>(
                    future: _storageService.getSetting('monthly_budget', 0.0),
                    builder: (context, snapshot) => ExpenseSummaryCard(
                      totalExpenses: total,
                      recentExpenses: recent,
                      monthlyBudget: snapshot.data ?? 0.0,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildChartsSection(categories, daily, theme),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 1,
              child: Column(
                children: [
                  _buildHealthScoreSection(recent, theme),
                  const SizedBox(height: 24),
                  _buildRecentTransactionsSection(recent, theme),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMobileLayout(double total, List<Expense> recent, Map<ExpenseCategory, double> categories, Map<String, double> daily, ThemeData theme) {
    return Column(
      children: [
        FutureBuilder<dynamic>(
          future: _storageService.getSetting('monthly_budget', 0.0),
          builder: (context, snapshot) => ExpenseSummaryCard(
            totalExpenses: total,
            recentExpenses: recent,
            monthlyBudget: snapshot.data ?? 0.0,
          ),
        ),
        const SizedBox(height: 16),
        _buildHealthScoreSection(recent, theme),
        const SizedBox(height: 16),
        _buildChartsSection(categories, daily, theme),
        const SizedBox(height: 16),
        _buildRecentTransactionsSection(recent, theme),
      ],
    );
  }

  Widget _buildHealthScoreSection(List<Expense> recent, ThemeData theme) {
    return FutureBuilder<dynamic>(
      future: _storageService.getSetting('monthly_budget', 0.0),
      builder: (context, budgetSnapshot) {
        return FutureBuilder<double>(
          future: _calculateFinancialHealthScore(recent, budgetSnapshot.data ?? 0.0),
          builder: (context, scoreSnapshot) {
            final score = scoreSnapshot.data ?? 0.0;
            final scoreColor = score >= 80 ? AppColors.success : score >= 60 ? AppColors.warning : AppColors.error;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Financial Health', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        Text('${score.toStringAsFixed(0)}%', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: scoreColor)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(value: score / 100, minHeight: 8, borderRadius: BorderRadius.circular(4), valueColor: AlwaysStoppedAnimation(scoreColor)),
                    const SizedBox(height: 12),
                    Text(_getScoreDescription(score), style: theme.textTheme.bodySmall),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: OutlinedButton(onPressed: () => Navigator.pushNamed(context, '/ai'), child: const Text('AI Insights'))),
                        const SizedBox(width: 8),
                        Expanded(child: ElevatedButton(onPressed: () => _openSetBudgetSheet(context), child: const Text('Set Budget'))),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildChartsSection(Map<ExpenseCategory, double> categories, Map<String, double> daily, ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Spending Trend', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  SizedBox(height: 200, child: SpendingTrendChart(dailyExpenses: daily)),
                ],
              ),
            ),
          ),
        ),
        if (MediaQuery.of(context).size.width > 1200) const SizedBox(width: 24),
        if (MediaQuery.of(context).size.width > 1200)
          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('By Category', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    SizedBox(height: 200, child: CategoryBreakdownChart(expensesByCategory: categories)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRecentTransactionsSection(List<Expense> recent, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8.0),
          child: Text('Recent Transactions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        RecentTransactionsCard(expenses: recent.take(6).toList()),
      ],
    );
  }
}
