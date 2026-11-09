import 'ledger_entities.dart';
import 'plan_entities.dart';

/// Pure Dart repository interface for FinTrix persistence (SRS Section 6).
///
/// Kept storage-agnostic so Drift + SQLCipher (NFR-04) can be plugged in
/// without modifying domain calculators or presentation widgets.
abstract class LedgerRepository {
  int get schemaVersion;

  Future<void> initialize({bool seedDefaults = true});

  /// Executes [action] atomically; rolls back in-memory state if an error occurs
  /// and persists only on commit (NFR-05).
  Future<T> runInTransaction<T>(Future<T> Function() action);

  Future<List<Account>> getAccounts();
  Future<void> saveAccount(Account account);
  Future<void> archiveAccount(String id);

  Future<List<Category>> getCategories();
  Future<void> saveCategory(Category category);

  Future<List<LedgerTransaction>> getTransactions({bool includeDeleted = false});
  Future<void> saveTransaction(LedgerTransaction transaction);
  Future<void> softDeleteTransaction(String id, DateTime deletedAt);
  Future<void> restoreTransaction(String id);
  Future<void> purgeExpiredDeleted(DateTime now);

  Future<List<CategoryBudget>> getBudgets();
  Future<void> saveBudget(CategoryBudget budget);
  Future<void> deleteBudget(String id);

  Future<List<RecurringBill>> getRecurringBills();
  Future<void> saveRecurringBill(RecurringBill bill);
  Future<void> deleteRecurringBill(String id);

  Future<List<Pocket>> getPockets();
  Future<void> savePocket(Pocket pocket);
  Future<void> deletePocket(String id);

  Future<List<SavingsGoal>> getGoals();
  Future<void> saveGoal(SavingsGoal goal);
  Future<void> deleteGoal(String id);

  Future<List<Holding>> getHoldings();
  Future<void> saveHolding(Holding holding);
  Future<void> deleteHolding(String id);

  Future<List<CaptureEvent>> getCaptureEvents();
  Future<void> saveCaptureEvent(CaptureEvent event);

  Future<void> clearAllData();
}

