import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cache/local_cache_service.dart';
import '../../data/repositories/admin_repository_impl.dart';
import '../../domain/entities/admin_entities.dart';
import '../../domain/repositories/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepositoryImpl();
});

final dynamicQrDoorSyncProvider = StateProvider<bool>((ref) => true);
final biometricTurnstileLockProvider = StateProvider<bool>((ref) => true);

class ExpensesNotifier extends Notifier<List<ExpenseEntry>> {
  ExpensesNotifier({this.preview = false});
  final bool preview;

  @override
  List<ExpenseEntry> build() {
    return ref.read(adminRepositoryProvider).fetchExpenses();
  }

  void addQuickExpense(String title, int amount) {
    final entry = ExpenseEntry(
      id: 'ex_${state.length + 1}',
      title: title,
      category: 'Operations',
      date: 'Today',
      amount: amount,
    );
    state = [entry, ...state];
    if (!preview && Firebase.apps.isNotEmpty) {
      final tenantId = LocalCacheService.instance.activeTenantId ?? 'default';
      FirebaseFirestore.instance
          .collection('tenants/$tenantId/expenses')
          .doc(entry.id)
          .set({
        'id': entry.id,
        'title': entry.title,
        'category': entry.category,
        'date': entry.date,
        'amount': entry.amount,
        'createdAt': DateTime.now().toIso8601String(),
      });
    }
  }
}

final expensesProvider = NotifierProvider<ExpensesNotifier, List<ExpenseEntry>>(
  ExpensesNotifier.new,
);

class StaffNotifier extends Notifier<List<StaffMember>> {
  StaffNotifier({this.preview = false});
  final bool preview;

  @override
  List<StaffMember> build() {
    return ref.read(adminRepositoryProvider).fetchStaff();
  }

  void markPaid(String staffId) {
    state = [
      for (final s in state)
        if (s.id == staffId) s.copyWith(paidThisMonth: true) else s,
    ];
    if (!preview && Firebase.apps.isNotEmpty) {
      final tenantId = LocalCacheService.instance.activeTenantId ?? 'default';
      FirebaseFirestore.instance
          .collection('tenants/$tenantId/staff')
          .doc(staffId)
          .set({'paidThisMonth': true}, SetOptions(merge: true));
    }
  }
}

final staffProvider =
    NotifierProvider<StaffNotifier, List<StaffMember>>(StaffNotifier.new);
