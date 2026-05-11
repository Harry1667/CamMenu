
import 'menu_item.dart';

class OrderRecord {
  final String id;
  final int timestamp;
  final List<MenuItem> items;
  final double totalAmount;
  final String currency;
  final String? imageBase64; // [NEW] Support for Base64 image storage
  final List<String> imagePaths; // Backwards compatibility for local history
  final String? imageUrl; // [NEW] Legacy support for Firebase Storage

  OrderRecord({
    required this.id,
    required this.timestamp,
    required this.items,
    required this.totalAmount,
    required this.currency,
    this.imagePaths = const [], 
    this.imageBase64,
    this.imageUrl,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timestamp': timestamp,
      'items': items.map((item) => item.toJson()).toList(),
      'totalAmount': totalAmount,
      'currency': currency,
      'imagePaths': imagePaths,
      'imageBase64': imageBase64,
      'imageUrl': imageUrl,
    };
  }

  factory OrderRecord.fromJson(Map<String, dynamic> json) {
    var itemsList = json['items'] as List;
    List<MenuItem> items = itemsList.map((i) => MenuItem.fromJson(i)).toList();

    return OrderRecord(
      id: json['id'],
      timestamp: json['timestamp'],
      items: items,
      totalAmount: (json['totalAmount'] as num).toDouble(),
      currency: json['currency'],
      imagePaths: (json['imagePaths'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      imageBase64: json['imageBase64'],
      imageUrl: json['imageUrl'],
    );
  }
}
