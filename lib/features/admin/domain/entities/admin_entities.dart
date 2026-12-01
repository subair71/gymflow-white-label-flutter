import 'package:flutter/foundation.dart';

@immutable
class ExpenseEntry {
  final String id;
  final String title;
  final String category;
  final String date;
  final int amount;

  const ExpenseEntry({
    required this.id,
    required this.title,
    required this.category,
    required this.date,
    required this.amount,
  });
}

@immutable
class StaffMember {
  final String id;
  final String name;
  final String roleLabel;
  final String permissions;
  final int monthlySalary;
  final bool paidThisMonth;

  const StaffMember({
    required this.id,
    required this.name,
    required this.roleLabel,
    required this.permissions,
    required this.monthlySalary,
    required this.paidThisMonth,
  });

  StaffMember copyWith({bool? paidThisMonth}) {
    return StaffMember(
      id: id,
      name: name,
      roleLabel: roleLabel,
      permissions: permissions,
      monthlySalary: monthlySalary,
      paidThisMonth: paidThisMonth ?? this.paidThisMonth,
    );
  }
}
