class FamilyPlan {
  final String payer;
  final List<String> members;
  final DateTime? renewal;
  const FamilyPlan(this.payer, this.members, this.renewal);
}

abstract interface class FamilyRepository {
  Stream<FamilyPlan> watch(String gym, String payer);
  String requestId();
  Future<void> link(String gym, String payer, String member);
  Future<void> remove(String gym, String payer, String member);
  Future<void> renew(String gym, FamilyPlan plan, String id, int days,
      int minor, String method);
}
