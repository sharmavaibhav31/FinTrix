/// Externalized UI strings (FR-SEC-07: all strings externalised from day one).
class AppStrings {
  const AppStrings._();

  static const String appName = 'FinTrix';

  // Navigation (SRS Section 7)
  static const String navHome = 'Home';
  static const String navActivity = 'Activity';
  static const String navAdd = 'Add';
  static const String navPlan = 'Plan';
  static const String navWealth = 'Wealth';

  // Home sections (SRS Section 7)
  static const String safeToSpendToday = 'Safe to spend today';
  static const String shortfallWarning = 'Shortfall this cycle';
  static const String captureInbox = 'Capture inbox';
  static const String upcomingBills = 'Upcoming bills';
  static const String pocketsAndGoals = 'Pockets and goals';
  static const String recentActivity = 'Recent activity';
  static const String viewCalculation = 'See calculation';

  // Empty & states
  static const String emptyActivityTitle = 'No entries yet';
  static const String emptyActivityBody =
      'Add an expense, paste a bank message, or import a statement.';
  static const String emptyBillsTitle = 'No upcoming bills';
  static const String emptyBillsBody =
      'Recurring bills you add appear here before they are due.';
  static const String emptyCaptureTitle = 'Nothing waiting for review';
  static const String emptyCaptureBody =
      'Low-confidence captured messages appear here for confirmation.';

  // Actions
  static const String addTransaction = 'Add entry';
  static const String pasteMessage = 'Paste bank message';
  static const String designGallery = 'Design system gallery';
  static const String settings = 'Settings';
  static const String hideAmounts = 'Hide amounts';
  static const String showAmounts = 'Show amounts';

  // Safe to spend empty copy
  static const String safeToSpendEmptyBody =
      'Add an account or record an entry to see how much you can safely spend today.';
  static const String emptyWealthTitle = 'No accounts or goals yet';
  static const String emptyWealthBody =
      'Add your accounts, pockets, goals, or holdings to track your net worth.';

  // Settings (FR-SEC-06, FR-SEC-08)
  static const String appearanceSection = 'Appearance';
  static const String themeLabel = 'Theme';
  static const String themeSystem = 'System';
  static const String themeLight = 'Light';
  static const String themeDark = 'Dark';
  static const String privacySection = 'Privacy';
  static const String hideAmountsSubtitle =
      'Mask balances and amounts across the app.';
  static const String budgetCycleSection = 'Budget cycle';
  static const String cycleStartDay = 'Cycle start day';
  static const String cycleStartDaySubtitle =
      'Day of the month your budget cycle begins (1 to 31).';
  static const String aboutSection = 'About';
  static const String appVersionLabel = 'Version';
  static const String appVersionValue = '2.0.0+2';
  static const String noNetworkCallsLine = 'FinTrix makes no network calls.';
  static const String developerSection = 'Developer';
  static const String designGallerySubtitle =
      'Inspect tokens, typography, and components.';
  static const String dayPrefix = 'Day';
  static const String save = 'Save';
  static const String cancel = 'Cancel';
  static const String undo = 'Undo';
  static const String delete = 'Delete';
  static const String edit = 'Edit';
  static const String skip = 'Skip';
  static const String next = 'Next';
  static const String done = 'Done';
  static const String back = 'Back';

  // Onboarding (FR-ONB-01, FR-ONB-02)
  static const String onboardingTitle = 'Quick setup';
  static const String onboardingStep1Title = 'Income profile';
  static const String onboardingStep1Body =
      'Choose your income type and approximate monthly amount. You can skip or change this anytime.';
  static const String onboardingStep2Title = 'Pay day';
  static const String onboardingStep2Body =
      'Pick the day your budget cycle starts (1 to 31).';
  static const String onboardingStep3Title = 'Opening balances';
  static const String onboardingStep3Body =
      'Set starting balances for your Cash and Primary Bank accounts.';
  static const String monthlyIncomeLabel = 'Monthly income (optional)';

  // Add & Activity (FR-TXN-01..09)
  static const String expenseLabel = 'Expense';
  static const String incomeLabel = 'Income';
  static const String transferLabel = 'Transfer';
  static const String accountLabel = 'Account';
  static const String fromAccountLabel = 'From account';
  static const String toAccountLabel = 'To account';
  static const String categoryLabel = 'Category';
  static const String payeeHint = 'Payee or merchant (optional)';
  static const String noteHint = 'Note (optional)';
  static const String invalidAmountError = 'Enter an amount greater than ₹0.';
  static const String amountTooLargeError = 'Amount exceeds maximum limit.';
  static const String sameAccountTransferError =
      'Choose two different accounts for a transfer.';
  static const String entrySaved = 'Entry saved';
  static const String entryUpdated = 'Entry updated';
  static const String entryDeleted = 'Entry deleted';
  static const String searchEntriesHint = 'Search payee, note, or category';
  static const String allLabel = 'All';
  static const String editEntryTitle = 'Edit entry';

  // Home calculation sheet (FR-BUD-05)
  static const String calculationTitle = 'How Safe to Spend is calculated';
  static const String spendableBalanceLabel = 'Spendable balance';
  static const String unpaidBillsLabel = 'Unpaid bills this cycle';
  static const String goalContributionsLabel = 'Goal contributions';
  static const String reservedPocketsLabel = 'Reserved pockets';
  static const String daysLeftLabel = 'Days left (including today)';
  static const String dailySafeToSpendLabel = 'Safe to spend per day';
  static const String perDaySuffix = '/day';
}

