enum FacilityKind {
  equipment(
      'Equipment', 'Ready', ['Ready', 'Inspection due', 'Out of service']),
  locker('Lockers', 'Available', ['Available', 'Assigned', 'Maintenance']),
  stock('Inventory', 'In stock', ['In stock']);

  const FacilityKind(this.title, this.initial, this.states);
  final String title, initial;
  final List<String> states;
}

class FacilityAsset {
  final String id, label, status, note;
  final int quantity, reorder;
  final FacilityKind kind;
  const FacilityAsset(this.id, this.kind, this.label, this.status, this.note,
      this.quantity, this.reorder);
}

abstract interface class FacilityRepository {
  Stream<List<FacilityAsset>> watch(String gym, FacilityKind kind);
  Future<void> add(
      String gym, FacilityKind kind, String name, int quantity, int reorder);
  Future<void> update(
      String gym, FacilityAsset asset, String status, String note);
  Future<void> adjustStock(String gym, FacilityAsset asset, int delta,
      String reference, String operationId);
  String newOperationId();
}
