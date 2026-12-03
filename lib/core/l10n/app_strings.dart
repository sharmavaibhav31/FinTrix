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
}

