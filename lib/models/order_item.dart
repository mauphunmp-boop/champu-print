// lib/models/order_item.dart
// Model cho từng món trong đơn hàng

class OrderOption {
  final String label; // "Size", "Topping", "Độ ngọt", v.v.
  final String value; // "500ml", "Trân châu trắng", "70%", v.v.

  OrderOption({required this.label, required this.value});

  @override
  String toString() => '$label: $value';
}

class OrderItem {
  final int quantity;
  final String name;
  final List<OrderOption> options; // Tất cả tùy chọn theo thứ tự xuất hiện
  final String? note;

  OrderItem({
    required this.quantity,
    required this.name,
    required this.options,
    this.note,
  });

  /// Trả về tất cả options dưới dạng text để in
  List<String> get optionLines {
    final lines = <String>[];
    for (final opt in options) {
      if (opt.value.trim().isNotEmpty) {
        lines.add('${opt.label}: ${opt.value}');
      }
    }
    if (note != null && note!.trim().isNotEmpty) {
      lines.add('Ghi chú: $note');
    }
    return lines;
  }
}

class Order {
  final String? orderId;       // Mã đơn: GF-205, v.v.
  final String sourceApp;      // "GrabFood", "ShopeeFood", "BeFood", v.v.
  final DateTime receivedAt;
  final List<OrderItem> items;
  final String rawText;        // Lưu toàn bộ raw text gốc để debug

  Order({
    this.orderId,
    required this.sourceApp,
    required this.receivedAt,
    required this.items,
    required this.rawText,
  });

  int get totalItems => items.fold(0, (sum, item) => sum + item.quantity);
}

class LabelData {
  final String sourceApp;
  final String? orderId;
  final DateTime printedAt;
  final OrderItem item;
  final int itemIndex;    // Vị trí trong đơn: 1, 2, 3...
  final int totalItems;  // Tổng số món trong đơn

  LabelData({
    required this.sourceApp,
    this.orderId,
    required this.printedAt,
    required this.item,
    required this.itemIndex,
    required this.totalItems,
  });
}
