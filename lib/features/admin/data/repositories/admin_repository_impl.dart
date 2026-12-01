import '../../domain/entities/admin_entities.dart';
import '../../domain/repositories/admin_repository.dart';

class AdminRepositoryImpl implements AdminRepository {
  @override
  List<ExpenseEntry> fetchExpenses() {
    return const [
      ExpenseEntry(
        id: 'ex_1',
        title: 'Facility Lease & Maintenance',
        category: 'Rent',
        date: '01 Nov 2026',
        amount: 25000,
      ),
      ExpenseEntry(
        id: 'ex_2',
        title: 'Electricity & AC Servicing',
        category: 'Utilities',
        date: '14 Nov 2026',
        amount: 9500,
      ),
      ExpenseEntry(
        id: 'ex_3',
        title: 'Cable Pulley Replacement',
        category: 'Equipment',
        date: '22 Nov 2026',
        amount: 7500,
      ),
    ];
  }

  @override
  List<StaffMember> fetchStaff() {
    return const [
      StaffMember(
        id: 'st_1',
        name: 'Sandeep Kumar',
        roleLabel: 'Owner',
        permissions: 'Full finance, staff & branch access',
        monthlySalary: 0,
        paidThisMonth: true,
      ),
      StaffMember(
        id: 'st_2',
        name: 'Kavya Ramesh',
        roleLabel: 'Front desk',
        permissions: 'Check-ins, renewals',
        monthlySalary: 16500,
        paidThisMonth: false,
      ),
      StaffMember(
        id: 'st_3',
        name: 'Vishnu Raj',
        roleLabel: 'Head coach',
        permissions: 'Classes & PT',
        monthlySalary: 28000,
        paidThisMonth: false,
      ),
    ];
  }
}
