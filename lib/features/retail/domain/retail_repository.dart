class RetailItem {
  final String id, label;
  final int stock;
  const RetailItem(this.id, this.label, this.stock);
}

class BasketItem {
  final RetailItem item;
  final int quantity, unitMinor;
  const BasketItem(this.item, this.quantity, this.unitMinor);
  int get total => quantity * unitMinor;
}

class Receipt {
  final String id, method, currency;
  final int totalMinor;
  final List<BasketItem> lines;
  final DateTime at;
  const Receipt(this.id, this.method, this.currency, this.totalMinor, this.at,
      this.lines);
}

abstract interface class RetailRepository {
  Stream<List<RetailItem>> stock(String gym);
  Stream<List<Receipt>> receipts(String gym);
  String newReceiptId();
  Future<void> checkout(String id, String method, List<BasketItem> basket);
}
