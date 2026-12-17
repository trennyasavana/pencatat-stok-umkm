import '../models/product.dart';
import '../models/stock_mutation.dart';

class StockValidationException implements Exception {
  final String message;

  const StockValidationException(this.message);

  @override
  String toString() => message;
}

abstract class StockRepository {
  Future<List<Product>> getProducts();

  Future<Product?> getProductById(int productId);

  Future<int> addProduct(Product product);

  Future<void> updateProduct(Product product);

  /// Menolak penghapusan jika barang masih memiliki riwayat mutasi.
  Future<void> deleteProduct(int productId);

  Future<List<StockMutation>> getMutations({int? productId});

  /// Menambah mutasi dan memastikan stok akhir barang tidak kurang dari 0.
  Future<int> addMutation(StockMutation mutation);

  /// Mengubah mutasi dan memastikan stok akhir barang tidak kurang dari 0.
  Future<void> updateMutation(StockMutation mutation);

  /// Menghapus mutasi dan memastikan stok akhir barang tidak kurang dari 0.
  Future<void> deleteMutation(int mutationId);
}