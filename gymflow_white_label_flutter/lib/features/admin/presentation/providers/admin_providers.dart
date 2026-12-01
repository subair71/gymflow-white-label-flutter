import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/admin_repository_impl.dart';
import '../../domain/entities/admin_entities.dart';
import '../../domain/repositories/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepositoryImpl();
});

final dynamicQrDoorSyncProvider = StateProvider<bool>((ref) => true);
final biometricTurnstileLockProvider = StateProvider<bool>((ref) => true);

class ExpensesNotifier extends Notifier<List<ExpenseEntry>> {
  @override
  List<ExpenseEntry> build() {
    return ref.read(adminRepositoryProvider).fetchExpenses();
  }

  void addQuickExpense(String title, int amount) {
    state = [
      ExpenseEntry(
        id: 'ex_${state.length + 1}',
        title: title,
        category: 'Operations',
        date: 'Today',
        amount: amount,
      ),
      ...state,
    ];
  }
}

final expensesProvider =
    NotifierProvider<ExpensesNotifier, List<ExpenseEntry>>(
  ExpensesNotifier.new,
);

class StaffNotifier extends Notifier<List<StaffMember>> {
  @override
  List<StaffMember> build() {
    return ref.read(adminRepositoryProvider).fetchStaff();
  }

  void markPaid(String staffId) {
    state = [
      for (final s in state)
        if (s.id == staffId) s.copyWith(paidThisMonth: true) else s,
    ];
  }
}

final staffProvider =
    NotifierProvider<StaffNotifier, List<StaffMember>>(StaffNotifier.new);
