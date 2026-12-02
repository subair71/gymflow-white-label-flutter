class GymBranch {
  final String id, name, status;
  final DateTime until;
  const GymBranch(this.id, this.name, this.status, this.until);
}

abstract interface class BranchRepository {
  Future<List<GymBranch>> owned();
  Future<void> select(String id);
  Future<void> create(String id, String name, String requestId);
}
