
class MenuItem {
  final String id;
  final String category;
  final String originalName;
  final String translatedName;
  final String? description;
  final double price;
  final String currency;
  int quantity;
  final List<String> tags; // e.g. ['vegetarian', 'spicy', 'seafood']

  MenuItem({
    required this.id,
    required this.category,
    required this.originalName,
    required this.translatedName,
    this.description,
    required this.price,
    required this.currency,
    this.quantity = 0,
    this.tags = const [],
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
    List<String>? tags,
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
      tags: tags ?? this.tags,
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
      'tags': tags,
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
      tags: (json['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
    );
  }
}
