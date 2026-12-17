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

  factory Product.fromMap(Map<String, dynamic> map, {int? currentStock}) {
    return Product(
      id: (map['id'] as num?)?.toInt(),
      name: (map['name'] as String?) ?? '',
      unit: (map['unit'] as String?) ?? 'pcs',
      minStock: (map['min_stock'] as num?)?.toInt() ?? 0,
      currentStock:
          currentStock ?? (map['current_stock'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is Product &&
            other.id == id &&
            other.name == name &&
            other.unit == unit &&
            other.minStock == minStock &&
            other.currentStock == currentStock &&
            other.createdAt == createdAt);
  }

  @override
  int get hashCode =>
      Object.hash(id, name, unit, minStock, currentStock, createdAt);
}