import 'package:flutter_test/flutter_test.dart';
import 'package:pencatat_stok_umkm/data/models/stock_mutation.dart';
import 'package:pencatat_stok_umkm/data/repositories/in_memory_stock_repository.dart';
import 'package:pencatat_stok_umkm/viewmodel/inventory_view_model.dart';

void main() {
  late InMemoryStockRepository repository;
  late InventoryViewModel viewModel;

  setUp(() async {
    repository = InMemoryStockRepository();
    viewModel = InventoryViewModel(repository);
    await viewModel.loadAll();
  });

  group('Aturan anti-stok negatif', () {
    test('menolak stok keluar yang melebihi stok tersedia', () async {
      await viewModel.addProduct(name: 'Kopi Bubuk', unit: 'pack', minStock: 3);
      final productId = viewModel.allProducts.first.id!;

      await viewModel.addMutation(
        productId: productId,
        type: MutationType.inStock,
        qty: 5,
        note: 'Stok awal',
      );

      final rejected = await viewModel.addMutation(
        productId: productId,
        type: MutationType.outStock,
        qty: 6,
        note: 'Keluar berlebih',
      );

      expect(rejected, isFalse);
      expect(viewModel.errorMessage, isNotNull);
      expect(viewModel.allProducts.first.currentStock, 5);
    });

    test('menolak pengubahan mutasi jika hasil simulasi stok negatif', () async {
      await viewModel.addProduct(name: 'Gula Pasir', unit: 'kg', minStock: 2);
      final productId = viewModel.allProducts.first.id!;

      await viewModel.addMutation(
        productId: productId,
        type: MutationType.inStock,
        qty: 10,
      );
      await viewModel.addMutation(
        productId: productId,
        type: MutationType.outStock,
        qty: 4,
      );

      final outMutation = viewModel.allMutations.first;
      final rejectedUpdate = await viewModel.updateMutation(
        existing: outMutation,
        type: MutationType.outStock,
        qty: 12,
        note: 'Ubah jadi melebihi stok',
      );

      expect(rejectedUpdate, isFalse);
      expect(viewModel.errorMessage, isNotNull);
      expect(viewModel.allProducts.first.currentStock, 6);
    });

    test('menolak penghapusan mutasi masuk jika menyisakan stok negatif', () async {
      await viewModel.addProduct(name: 'Minyak Goreng', unit: 'liter', minStock: 2);
      final productId = viewModel.allProducts.first.id!;

      await viewModel.addMutation(
        productId: productId,
        type: MutationType.inStock,
        qty: 8,
        note: 'Masuk pertama',
      );
      await viewModel.addMutation(
        productId: productId,
        type: MutationType.outStock,
        qty: 5,
        note: 'Terjual',
      );

      final inMutation = viewModel.allMutations.firstWhere(
        (m) => m.type == MutationType.inStock,
      );

      final rejectedDelete = await viewModel.deleteMutation(inMutation.id!);

      expect(rejectedDelete, isFalse);
      expect(viewModel.errorMessage, isNotNull);
      expect(viewModel.allProducts.first.currentStock, 3);
    });
  });

  group('Perubahan state ViewModel dan penyimpanan Repository', () {
    test('memperbarui stok, ringkasan, dan daftar mutasi setelah mutasi ditambahkan', () async {
      await viewModel.addProduct(name: 'Teh Celup', unit: 'box', minStock: 5);
      final productId = viewModel.allProducts.first.id!;

      expect(viewModel.totalProductsCount, 1);
      expect(viewModel.lowStockCount, 1);
      expect(viewModel.allProducts.first.currentStock, 0);

      final addedIn = await viewModel.addMutation(
        productId: productId,
        type: MutationType.inStock,
        qty: 12,
        note: 'Kulakan pagi',
      );

      expect(addedIn, isTrue);
      expect(viewModel.allProducts.first.currentStock, 12);
      expect(viewModel.totalStockUnits, 12);
      expect(viewModel.lowStockCount, 0);
      expect(viewModel.allMutations.length, 1);

      final addedOut = await viewModel.addMutation(
        productId: productId,
        type: MutationType.outStock,
        qty: 8,
        note: 'Penjualan siang',
      );

      expect(addedOut, isTrue);
      expect(viewModel.allProducts.first.currentStock, 4);
      expect(viewModel.totalStockUnits, 4);
      expect(viewModel.lowStockCount, 1);
      expect(viewModel.allMutations.length, 2);

      final storedMutations = await repository.getMutations(productId: productId);
      expect(storedMutations.length, 2);
    });
  });
}