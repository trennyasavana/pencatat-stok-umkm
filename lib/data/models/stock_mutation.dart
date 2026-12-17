enum MutationType {
  inStock('IN'),
  outStock('OUT');

  final String code;
  const MutationType(this.code);

  static MutationType fromCode(String code) {
    return code.toUpperCase() == 'OUT'
        ? MutationType.outStock
        : MutationType.inStock;
  }
}

class StockMutation {
  final int? id;
  final int productId;
  final MutationType type;
  final int qty;
  final String note;
  final DateTime createdAt;

  const StockMutation({
    this.id,
    required this.productId,
    required this.type,
    required this.qty,
    this.note = '',
    required this.createdAt,
  });

  int get signedDelta => type == MutationType.inStock ? qty : -qty;

  StockMutation copyWith({
    int? id,
    int? productId,
    MutationType? type,
    int? qty,
    String? note,
    DateTime? createdAt,
  }) {
    return StockMutation(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      type: type ?? this.type,
      qty: qty ?? this.qty,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'product_id': productId,
      'type': type.code,
      'qty': qty,
      'note': note.trim(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory StockMutation.fromMap(Map<String, dynamic> map) {
    return StockMutation(
      id: map['id'] as int?,
      productId: (map['product_id'] as int?) ?? 0,
      type: MutationType.fromCode((map['type'] as String?) ?? 'IN'),
      qty: (map['qty'] as int?) ?? 0,
      note: (map['note'] as String?) ?? '',
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}