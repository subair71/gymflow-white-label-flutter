class WorkOrder {
  final String id, asset, label, issue, assigned, status;
  final DateTime inspection;
  const WorkOrder(this.id, this.asset, this.label, this.issue, this.assigned,
      this.status, this.inspection);
}

abstract interface class WorkOrderRepository {
  Stream<List<WorkOrder>> watch(String gym);
  Future<void> open(String gym, String asset, String label, String issue,
      String assigned, DateTime inspection);
  Future<void> advance(String gym, WorkOrder ticket);
}
