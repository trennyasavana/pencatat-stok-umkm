import '../models/product.dart';
import '../models/stock_mutation.dart';
import 'stock_repository.dart';

class InMemoryStockRepository implements StockRepository {
  final List<Product> _products = [];
  final List<StockMutation> _mutations = [];
  int _nextProductId = 1;
  int _nextMutationId = 1;

  int _calculateStockForProduct(
    int productId, {
    List<StockMutation>? customMutations,
  }) {
    final source = customMutations ?? _mutations;
    var total = 0;
    for (final m in source) {
      if (m.productId == productId) {
        total += m.signedDelta;
      }
    }
    return total;
  }

  Product _attachCurrentStock(Product product) {
    final id = product.id;
    final stock = id == null ? 0 : _calculateStockForProduct(id);
    return product.copyWith(currentStock: stock);
  }

  void _validateProductFields(Product product) {
    if (product.name.trim().isEmpty) {
      throw const StockValidationException('Nama barang wajib diisi.');
    }
    if (product.unit.trim().isEmpty) {
      throw const StockValidationException('Satuan barang wajib diisi.');
    }
    if (product.minStock < 0) {
      throw const StockValidationException(
        'Batas stok minimum tidak boleh kurang dari 0.',
      );
    }
  }

  @override
  Future<List<Product>> getProducts() async {
    final list = _products.map(_attachCurrentStock).toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  @override
  Future<Product?> getProductById(int productId) async {
    for (final product in _products) {
      if (product.id == productId) {
        return _attachCurrentStock(product);
      }
    }
    return null;
  }

  @override
  Future<int> addProduct(Product product) async {
    _validateProductFields(product);

    final id = _nextProductId++;
    final saved = product.copyWith(
      id: id,
      name: product.name.trim(),
      unit: product.unit.trim(),
    );
    _products.add(saved);
    return id;
  }

  @override
  Future<void> updateProduct(Product product) async {
    if (product.id == null) {
      throw const StockValidationException('ID barang tidak valid.');
    }
    _validateProductFields(product);

    final index = _products.indexWhere((p) => p.id == product.id);
    if (index == -1) {
      throw const StockValidationException('Barang tidak ditemukan.');
    }

    final existing = _products[index];
    _products[index] = existing.copyWith(
      name: product.name.trim(),
      unit: product.unit.trim(),
      minStock: product.minStock,
    );
  }

  @override
  Future<void> deleteProduct(int productId) async {
    final exists = _products.any((p) => p.id == productId);
    if (!exists) {
      throw const StockValidationException('Barang tidak ditemukan.');
    }

    final hasMutation = _mutations.any((m) => m.productId == productId);
    if (hasMutation) {
      throw const StockValidationException(
        'Barang tidak bisa dihapus karena sudah memiliki riwayat mutasi stok.',
      );
    }

    _products.removeWhere((p) => p.id == productId);
  }

  @override
  Future<List<StockMutation>> getMutations({int? productId}) async {
    final filtered = productId == null
        ? List<StockMutation>.from(_mutations)
        : _mutations.where((m) => m.productId == productId).toList();

    filtered.sort((a, b) {
      final dateCmp = b.createdAt.compareTo(a.createdAt);
      if (dateCmp != 0) {
        return dateCmp;
      }
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
    return filtered;
  }

  @override
  Future<int> addMutation(StockMutation mutation) async {
    if (mutation.qty <= 0) {
      throw const StockValidationException('Jumlah mutasi harus lebih dari 0.');
    }

    final exists = _products.any((p) => p.id == mutation.productId);
    if (!exists) {
      throw const StockValidationException('Barang terkait tidak ditemukan.');
    }

    final projectedStock =
        _calculateStockForProduct(mutation.productId) + mutation.signedDelta;
    if (projectedStock < 0) {
      throw StockValidationException(
        'Stok tidak mencukupi. Sisa stok tidak boleh kurang dari 0 (hasil simulasi: $projectedStock).',
      );
    }

    final id = _nextMutationId++;
    final saved = mutation.copyWith(id: id, note: mutation.note.trim());
    _mutations.add(saved);
    return id;
  }

  @override
  Future<void> updateMutation(StockMutation mutation) async {
    if (mutation.id == null) {
      throw const StockValidationException('ID mutasi tidak valid.');
    }
    if (mutation.qty <= 0) {
      throw const StockValidationException('Jumlah mutasi harus lebih dari 0.');
    }

    final index = _mutations.indexWhere((m) => m.id == mutation.id);
    if (index == -1) {
      throw const StockValidationException('Data mutasi tidak ditemukan.');
    }

    final productExists = _products.any((p) => p.id == mutation.productId);
    if (!productExists) {
      throw const StockValidationException('Barang terkait tidak ditemukan.');
    }

    final original = _mutations[index];
    final simulated = List<StockMutation>.from(_mutations);
    simulated[index] = mutation.copyWith(note: mutation.note.trim());

    final affectedProductIds = {original.productId, mutation.productId};
    for (final pid in affectedProductIds) {
      final projectedStock = _calculateStockForProduct(
        pid,
        customMutations: simulated,
      );
      if (projectedStock < 0) {
        throw StockValidationException(
          'Perubahan mutasi ditolak karena membuat stok menjadi negatif ($projectedStock).',
        );
      }
    }

    _mutations[index] = simulated[index];
  }

  @override
  Future<void> deleteMutation(int mutationId) async {
    final index = _mutations.indexWhere((m) => m.id == mutationId);
    if (index == -1) {
      throw const StockValidationException('Data mutasi tidak ditemukan.');
    }

    final target = _mutations[index];
    final simulated = List<StockMutation>.from(_mutations)..removeAt(index);

    final projectedStock = _calculateStockForProduct(
      target.productId,
      customMutations: simulated,
    );
    if (projectedStock < 0) {
      throw StockValidationException(
        'Penghapusan mutasi ditolak karena membuat stok menjadi negatif ($projectedStock).',
      );
    }

    _mutations.removeAt(index);
  }
}