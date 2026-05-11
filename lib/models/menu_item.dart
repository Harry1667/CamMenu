
class MenuItem {
  final String id;
  final String category;
  final String originalName;
  final String translatedName;
  final String? description;
  final double price;
  final String currency;
  int quantity;

  MenuItem({
    required this.id,
    required this.category,
    required this.originalName,
    required this.translatedName,
    this.description,
    required this.price,
    required this.currency,
    this.quantity = 0,
  });

  MenuItem copyWith({
    String? id,
    String? category,
    String? originalName,
    String? translatedName,
    String? description,
    double? price,
    String? currency,
    int? quantity,
  }) {
    return MenuItem(
      id: id ?? this.id,
      category: category ?? this.category,
      originalName: originalName ?? this.originalName,
      translatedName: translatedName ?? this.translatedName,
      description: description ?? this.description,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      quantity: quantity ?? this.quantity,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category,
      'originalName': originalName,
      'translatedName': translatedName,
      'description': description,
      'price': price,
      'currency': currency,
      'quantity': quantity,
    };
  }

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    return MenuItem(
      id: json['id'],
      category: json['category'] ?? 'Main',
      originalName: json['originalName'],
      translatedName: json['translatedName'],
      description: json['description'],
      price: (json['price'] as num).toDouble(),
      currency: json['currency'],
      quantity: json['quantity'] ?? 0,
    );
  }
}
