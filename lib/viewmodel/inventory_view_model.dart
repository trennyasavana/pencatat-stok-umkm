import 'package:flutter/foundation.dart';

import '../data/models/product.dart';
import '../data/models/stock_mutation.dart';
import '../data/repositories/stock_repository.dart';

class InventoryViewModel extends ChangeNotifier {
  final StockRepository _repository;

  InventoryViewModel(this._repository);

  List<Product> _products = [];
  List<StockMutation> _mutations = [];

  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  String _searchQuery = '';
  bool _onlyLowStock = false;
  MutationType? _mutationFilter;

  List<Product> get allProducts => List.unmodifiable(_products);
  List<StockMutation> get allMutations => List.unmodifiable(_mutations);

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  String get searchQuery => _searchQuery;
  bool get onlyLowStock => _onlyLowStock;
  MutationType? get mutationFilter => _mutationFilter;

  int get totalProductsCount => _products.length;

  int get totalStockUnits =>
      _products.fold(0, (sum, item) => sum + item.currentStock);

  int get lowStockCount =>
      _products.where((item) => item.isLowStock).length;

  bool get isEmpty => !_isLoading && _products.isEmpty;

  List<Product> get filteredProducts {
    final query = _searchQuery.trim().toLowerCase();
    return _products.where((product) {
      final matchesQuery =
          query.isEmpty || product.name.toLowerCase().contains(query);
      final matchesLowStock = !_onlyLowStock || product.isLowStock;
      return matchesQuery && matchesLowStock;
    }).toList();
  }

  List<StockMutation> get filteredMutations {
    if (_mutationFilter == null) return allMutations;
    return _mutations.where((m) => m.type == _mutationFilter).toList();
  }

  List<StockMutation> mutationsForProduct(int productId) {
    return _mutations.where((m) => m.productId == productId).toList();
  }

  String productNameById(int productId) {
    for (final p in _products) {
      if (p.id == productId) return p.name;
    }
    return 'Barang #$productId';
  }

  String productUnitById(int productId) {
    for (final p in _products) {
      if (p.id == productId) return p.unit;
    }
    return 'pcs';
  }

  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setOnlyLowStock(bool value) {
    _onlyLowStock = value;
    notifyListeners();
  }

  void setMutationFilter(MutationType? type) {
    _mutationFilter = type;
    notifyListeners();
  }

  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.getProducts(),
        _repository.getMutations(),
      ]);
      _products = results[0] as List<Product>;
      _mutations = results[1] as List<StockMutation>;
    } on StockValidationException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat data inventaris.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addProduct({
    required String name,
    required String unit,
    required int minStock,
  }) async {
    return _runWriteAction(() async {
      final product = Product(
        name: name,
        unit: unit,
        minStock: minStock,
        createdAt: DateTime.now(),
      );
      await _repository.addProduct(product);
      _successMessage = 'Barang berhasil ditambahkan.';
    });
  }

  Future<bool> updateProduct({
    required Product existing,
    required String name,
    required String unit,
    required int minStock,
  }) async {
    return _runWriteAction(() async {
      final updated = existing.copyWith(
        name: name,
        unit: unit,
        minStock: minStock,
      );
      await _repository.updateProduct(updated);
      _successMessage = 'Data barang berhasil diperbarui.';
    });
  }

  Future<bool> deleteProduct(int productId) async {
    return _runWriteAction(() async {
      await _repository.deleteProduct(productId);
      _successMessage = 'Barang berhasil dihapus.';
    });
  }

  Future<bool> addMutation({
    required int productId,
    required MutationType type,
    required int qty,
    String note = '',
  }) async {
    return _runWriteAction(() async {
      final mutation = StockMutation(
        productId: productId,
        type: type,
        qty: qty,
        note: note,
        createdAt: DateTime.now(),
      );
      await _repository.addMutation(mutation);
      _successMessage = type == MutationType.inStock
          ? 'Stok masuk berhasil dicatat.'
          : 'Stok keluar berhasil dicatat.';
    });
  }

  Future<bool> updateMutation({
    required StockMutation existing,
    required MutationType type,
    required int qty,
    required String note,
  }) async {
    return _runWriteAction(() async {
      final updated = existing.copyWith(
        type: type,
        qty: qty,
        note: note,
      );
      await _repository.updateMutation(updated);
      _successMessage = 'Mutasi stok berhasil diperbarui.';
    });
  }

  Future<bool> deleteMutation(int mutationId) async {
    return _runWriteAction(() async {
      await _repository.deleteMutation(mutationId);
      _successMessage = 'Mutasi stok berhasil dihapus.';
    });
  }

  Future<bool> _runWriteAction(Future<void> Function() action) async {
    _errorMessage = null;
    _successMessage = null;
    try {
      await action();
      final results = await Future.wait([
        _repository.getProducts(),
        _repository.getMutations(),
      ]);
      _products = results[0] as List<Product>;
      _mutations = results[1] as List<StockMutation>;
      notifyListeners();
      return true;
    } on StockValidationException catch (e) {
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat menyimpan perubahan.';
      notifyListeners();
      return false;
    }
  }
}