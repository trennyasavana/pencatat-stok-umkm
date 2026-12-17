class Product {
  final int? id;
  final String name;
  final String unit;
  final int minStock;
  final int currentStock;
  final DateTime createdAt;

  const Product({
    this.id,
    required this.name,
    required this.unit,
    required this.minStock,
    this.currentStock = 0,
    required this.createdAt,
  });

  bool get isLowStock => currentStock <= minStock;

  Product copyWith({
    int? id,
    String? name,
    String? unit,
    int? minStock,
    int? currentStock,
    DateTime? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      minStock: minStock ?? this.minStock,
      currentStock: currentStock ?? this.currentStock,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name.trim(),
      'unit': unit.trim(),
      'min_stock': minStock,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Product.fromMap(Map<String, dynamic> map, {int currentStock = 0}) {
    return Product(
      id: map['id'] as int?,
      name: (map['name'] as String?) ?? '',
      unit: (map['unit'] as String?) ?? 'pcs',
      minStock: (map['min_stock'] as int?) ?? 0,
      currentStock: currentStock,
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}