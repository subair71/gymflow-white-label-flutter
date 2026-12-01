import '../entities/admin_entities.dart';

abstract interface class AdminRepository {
  List<ExpenseEntry> fetchExpenses();
  List<StaffMember> fetchStaff();
}
