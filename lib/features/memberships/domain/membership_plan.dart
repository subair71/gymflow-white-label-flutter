class MembershipPlan {
  final String id, name;
  final int days;
  final double? price;
  const MembershipPlan(this.id, this.name, this.days, this.price);
  static const standard =
      MembershipPlan('monthly_standard', 'Monthly Standard', 30, null);
}

abstract interface class MembershipPlans {
  Stream<List<MembershipPlan>> watch(String gym);
  Future<void> create(String gym, String name, int days, double price);
}
