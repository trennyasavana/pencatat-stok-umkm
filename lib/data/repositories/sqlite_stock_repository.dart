import 'package:sqflite/sqflite.dart';

import '../local/database_helper.dart';
import '../models/product.dart';
import '../models/stock_mutation.dart';
import 'stock_repository.dart';

class SqliteStockRepository implements StockRepository {
  final DatabaseHelper _dbHelper;

  SqliteStockRepository(this._dbHelper);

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

  Future<bool> _productExistsInTxn(Transaction txn, int productId) async {
    final rows = await txn.query(
      DatabaseHelper.tableProducts,
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [productId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> _calculateStockInTxn(Transaction txn, int productId) async {
    final rows = await txn.rawQuery(
      '''
      SELECT COALESCE(
        SUM(
          CASE
            WHEN type = 'IN' THEN qty
            WHEN type = 'OUT' THEN -qty
            ELSE 0
          END
        ),
        0
      ) AS total
      FROM ${DatabaseHelper.tableStockMutations}
      WHERE product_id = ?
      ''',
      [productId],
    );

    if (rows.isEmpty) {
      return 0;
    }
    return (rows.first['total'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<List<Product>> getProducts() async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery('''
      SELECT
        p.id,
        p.name,
        p.unit,
        p.min_stock,
        p.created_at,
        COALESCE(
          SUM(
            CASE
              WHEN m.type = 'IN' THEN m.qty
              WHEN m.type = 'OUT' THEN -m.qty
              ELSE 0
            END
          ),
          0
        ) AS current_stock
      FROM ${DatabaseHelper.tableProducts} p
      LEFT JOIN ${DatabaseHelper.tableStockMutations} m
        ON m.product_id = p.id
      GROUP BY p.id, p.name, p.unit, p.min_stock, p.created_at
      ORDER BY LOWER(p.name) ASC, p.id ASC
    ''');

    return rows.map(Product.fromMap).toList();
  }

  @override
  Future<Product?> getProductById(int productId) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        p.id,
        p.name,
        p.unit,
        p.min_stock,
        p.created_at,
        COALESCE(
          SUM(
            CASE
              WHEN m.type = 'IN' THEN m.qty
              WHEN m.type = 'OUT' THEN -m.qty
              ELSE 0
            END
          ),
          0
        ) AS current_stock
      FROM ${DatabaseHelper.tableProducts} p
      LEFT JOIN ${DatabaseHelper.tableStockMutations} m
        ON m.product_id = p.id
      WHERE p.id = ?
      GROUP BY p.id, p.name, p.unit, p.min_stock, p.created_at
      LIMIT 1
      ''',
      [productId],
    );

    if (rows.isEmpty) {
      return null;
    }
    return Product.fromMap(rows.first);
  }

  @override
  Future<int> addProduct(Product product) async {
    _validateProductFields(product);

    final db = await _dbHelper.database;
    final data = product.toMap()..remove('id');
    return db.insert(DatabaseHelper.tableProducts, data);
  }

  @override
  Future<void> updateProduct(Product product) async {
    if (product.id == null) {
      throw const StockValidationException('ID barang tidak valid.');
    }
    _validateProductFields(product);

    final db = await _dbHelper.database;
    final affected = await db.update(
      DatabaseHelper.tableProducts,
      {
        'name': product.name.trim(),
        'unit': product.unit.trim(),
        'min_stock': product.minStock,
      },
      where: 'id = ?',
      whereArgs: [product.id],
    );

    if (affected == 0) {
      throw const StockValidationException('Barang tidak ditemukan.');
    }
  }

  @override
  Future<void> deleteProduct(int productId) async {
    final db = await _dbHelper.database;
    try {
      await db.transaction((txn) async {
        final exists = await _productExistsInTxn(txn, productId);
        if (!exists) {
          throw const StockValidationException('Barang tidak ditemukan.');
        }

        final hasMutation = await txn.query(
          DatabaseHelper.tableStockMutations,
          columns: ['id'],
          where: 'product_id = ?',
          whereArgs: [productId],
          limit: 1,
        );
        if (hasMutation.isNotEmpty) {
          throw const StockValidationException(
            'Barang tidak bisa dihapus karena sudah memiliki riwayat mutasi stok.',
          );
        }

        await txn.delete(
          DatabaseHelper.tableProducts,
          where: 'id = ?',
          whereArgs: [productId],
        );
      });
    } on DatabaseException {
      throw const StockValidationException(
        'Barang tidak bisa dihapus karena masih terhubung dengan riwayat mutasi stok.',
      );
    }
  }

  @override
  Future<List<StockMutation>> getMutations({int? productId}) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DatabaseHelper.tableStockMutations,
      where: productId == null ? null : 'product_id = ?',
      whereArgs: productId == null ? null : [productId],
      orderBy: 'created_at DESC, id DESC',
    );

    return rows.map(StockMutation.fromMap).toList();
  }

  @override
  Future<int> addMutation(StockMutation mutation) async {
    if (mutation.qty <= 0) {
      throw const StockValidationException('Jumlah mutasi harus lebih dari 0.');
    }

    final db = await _dbHelper.database;
    return db.transaction((txn) async {
      final exists = await _productExistsInTxn(txn, mutation.productId);
      if (!exists) {
        throw const StockValidationException('Barang terkait tidak ditemukan.');
      }

      final currentStock = await _calculateStockInTxn(txn, mutation.productId);
      final projectedStock = currentStock + mutation.signedDelta;
      if (projectedStock < 0) {
        throw StockValidationException(
          'Stok tidak mencukupi. Sisa stok tidak boleh kurang dari 0 (hasil simulasi: $projectedStock).',
        );
      }

      final data = mutation.toMap()..remove('id');
      return txn.insert(DatabaseHelper.tableStockMutations, data);
    });
  }

  @override
  Future<void> updateMutation(StockMutation mutation) async {
    if (mutation.id == null) {
      throw const StockValidationException('ID mutasi tidak valid.');
    }
    if (mutation.qty <= 0) {
      throw const StockValidationException('Jumlah mutasi harus lebih dari 0.');
    }

    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final existingRows = await txn.query(
        DatabaseHelper.tableStockMutations,
        where: 'id = ?',
        whereArgs: [mutation.id],
        limit: 1,
      );
      if (existingRows.isEmpty) {
        throw const StockValidationException('Data mutasi tidak ditemukan.');
      }

      final original = StockMutation.fromMap(existingRows.first);

      final productExists = await _productExistsInTxn(txn, mutation.productId);
      if (!productExists) {
        throw const StockValidationException('Barang terkait tidak ditemukan.');
      }

      if (original.productId == mutation.productId) {
        final currentStock = await _calculateStockInTxn(txn, mutation.productId);
        final projectedStock =
            currentStock - original.signedDelta + mutation.signedDelta;
        if (projectedStock < 0) {
          throw StockValidationException(
            'Perubahan mutasi ditolak karena membuat stok menjadi negatif ($projectedStock).',
          );
        }
      } else {
        final oldProductStock =
            await _calculateStockInTxn(txn, original.productId);
        final projectedOld = oldProductStock - original.signedDelta;
        if (projectedOld < 0) {
          throw StockValidationException(
            'Perubahan mutasi ditolak karena membuat stok menjadi negatif ($projectedOld).',
          );
        }

        final newProductStock =
            await _calculateStockInTxn(txn, mutation.productId);
        final projectedNew = newProductStock + mutation.signedDelta;
        if (projectedNew < 0) {
          throw StockValidationException(
            'Perubahan mutasi ditolak karena membuat stok menjadi negatif ($projectedNew).',
          );
        }
      }

      await txn.update(
        DatabaseHelper.tableStockMutations,
        {
          'product_id': mutation.productId,
          'type': mutation.type.code,
          'qty': mutation.qty,
          'note': mutation.note.trim(),
          'created_at': mutation.createdAt.toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [mutation.id],
      );
    });
  }

  @override
  Future<void> deleteMutation(int mutationId) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final existingRows = await txn.query(
        DatabaseHelper.tableStockMutations,
        where: 'id = ?',
        whereArgs: [mutationId],
        limit: 1,
      );
      if (existingRows.isEmpty) {
        throw const StockValidationException('Data mutasi tidak ditemukan.');
      }

      final target = StockMutation.fromMap(existingRows.first);
      final currentStock = await _calculateStockInTxn(txn, target.productId);
      final projectedStock = currentStock - target.signedDelta;
      if (projectedStock < 0) {
        throw StockValidationException(
          'Penghapusan mutasi ditolak karena membuat stok menjadi negatif ($projectedStock).',
        );
      }

      await txn.delete(
        DatabaseHelper.tableStockMutations,
        where: 'id = ?',
        whereArgs: [mutationId],
      );
    });
  }
}