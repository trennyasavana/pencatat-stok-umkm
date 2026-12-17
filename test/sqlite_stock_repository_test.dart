import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pencatat_stok_umkm/data/local/database_helper.dart';
import 'package:pencatat_stok_umkm/data/models/product.dart';
import 'package:pencatat_stok_umkm/data/models/stock_mutation.dart';
import 'package:pencatat_stok_umkm/data/repositories/sqlite_stock_repository.dart';
import 'package:pencatat_stok_umkm/data/repositories/stock_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('SqliteStockRepository', () {
    late DatabaseHelper helper;
    late SqliteStockRepository repository;

    setUp(() {
      helper = DatabaseHelper.forTesting(databaseFactory: databaseFactoryFfi);
      repository = SqliteStockRepository(helper);
    });

    tearDown(() async {
      await helper.close();
    });

    test('CRUD barang, agregasi stok terkini, dan integritas hapus induk', () async {
      final kopiId = await repository.addProduct(
        Product(
          name: 'Kopi Arabika',
          unit: 'pack',
          minStock: 4,
          createdAt: DateTime(2026, 12, 17, 9, 0),
        ),
      );
      final tehId = await repository.addProduct(
        Product(
          name: 'Teh Hijau',
          unit: 'box',
          minStock: 2,
          createdAt: DateTime(2026, 12, 17, 9, 5),
        ),
      );

      await repository.addMutation(
        StockMutation(
          productId: kopiId,
          type: MutationType.inStock,
          qty: 10,
          note: 'Stok awal',
          createdAt: DateTime(2026, 12, 17, 10, 0),
        ),
      );
      await repository.addMutation(
        StockMutation(
          productId: kopiId,
          type: MutationType.outStock,
          qty: 6,
          note: 'Terjual',
          createdAt: DateTime(2026, 12, 17, 11, 0),
        ),
      );

      final kopi = await repository.getProductById(kopiId);
      expect(kopi, isNotNull);
      expect(kopi!.currentStock, 4);
      expect(kopi.isLowStock, isTrue);

      await expectLater(
        repository.deleteProduct(kopiId),
        throwsA(isA<StockValidationException>()),
      );

      await repository.deleteProduct(tehId);
      final remaining = await repository.getProducts();
      expect(remaining.length, 1);
      expect(remaining.first.id, kopiId);
    });

    test('mencegah stok negatif saat tambah, ubah, dan hapus mutasi di SQLite', () async {
      final productId = await repository.addProduct(
        Product(
          name: 'Gula Pasir',
          unit: 'kg',
          minStock: 3,
          createdAt: DateTime(2026, 12, 17, 8, 0),
        ),
      );

      final inId = await repository.addMutation(
        StockMutation(
          productId: productId,
          type: MutationType.inStock,
          qty: 8,
          note: 'Masuk',
          createdAt: DateTime(2026, 12, 17, 8, 30),
        ),
      );
      final outId = await repository.addMutation(
        StockMutation(
          productId: productId,
          type: MutationType.outStock,
          qty: 5,
          note: 'Keluar',
          createdAt: DateTime(2026, 12, 17, 9, 0),
        ),
      );

      // Tambah keluar melebihi sisa (sisa 3, keluar 4 -> ditolak)
      await expectLater(
        repository.addMutation(
          StockMutation(
            productId: productId,
            type: MutationType.outStock,
            qty: 4,
            createdAt: DateTime(2026, 12, 17, 9, 30),
          ),
        ),
        throwsA(isA<StockValidationException>()),
      );

      // Ubah mutasi keluar jadi 9 (melebihi total masuk 8 -> ditolak)
      await expectLater(
        repository.updateMutation(
          StockMutation(
            id: outId,
            productId: productId,
            type: MutationType.outStock,
            qty: 9,
            note: 'Ubah berlebih',
            createdAt: DateTime(2026, 12, 17, 9, 0),
          ),
        ),
        throwsA(isA<StockValidationException>()),
      );

      // Hapus mutasi masuk 8 saat sudah ada keluar 5 -> ditolak
      await expectLater(
        repository.deleteMutation(inId),
        throwsA(isA<StockValidationException>()),
      );

      final product = await repository.getProductById(productId);
      expect(product?.currentStock, 3);
    });

    test('data tetap tersimpan setelah database ditutup dan dibuka kembali', () async {
      final tempDir = await Directory.systemTemp.createTemp('stok_umkm_test_');
      final dbPath = p.join(tempDir.path, 'persist_test.db');

      try {
        final firstHelper = DatabaseHelper.forTesting(
          databaseFactory: databaseFactoryFfi,
          path: dbPath,
        );
        final firstRepo = SqliteStockRepository(firstHelper);

        final productId = await firstRepo.addProduct(
          Product(
            name: 'Minyak Goreng',
            unit: 'liter',
            minStock: 5,
            createdAt: DateTime(2026, 12, 17, 7, 0),
          ),
        );
        await firstRepo.addMutation(
          StockMutation(
            productId: productId,
            type: MutationType.inStock,
            qty: 12,
            note: 'Stok gudang',
            createdAt: DateTime(2026, 12, 17, 7, 30),
          ),
        );
        await firstHelper.close();

        // Buka ulang database dari file yang sama
        final reopenedHelper = DatabaseHelper.forTesting(
          databaseFactory: databaseFactoryFfi,
          path: dbPath,
        );
        final reopenedRepo = SqliteStockRepository(reopenedHelper);

        final products = await reopenedRepo.getProducts();
        final mutations = await reopenedRepo.getMutations(productId: productId);

        expect(products.length, 1);
        expect(products.first.name, 'Minyak Goreng');
        expect(products.first.currentStock, 12);
        expect(mutations.length, 1);
        expect(mutations.first.note, 'Stok gudang');

        await reopenedHelper.close();
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });
}