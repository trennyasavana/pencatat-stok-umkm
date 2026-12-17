import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static const String _defaultDbName = 'pencatat_stok_umkm.db';
  static const int _dbVersion = 1;

  static const String tableProducts = 'products';
  static const String tableStockMutations = 'stock_mutations';

  final String? _customPath;
  final DatabaseFactory? _customFactory;
  Database? _database;

  DatabaseHelper._({
    String? customPath,
    DatabaseFactory? customFactory,
  })  : _customPath = customPath,
        _customFactory = customFactory;

  static final DatabaseHelper instance = DatabaseHelper._();

  factory DatabaseHelper.forTesting({
    required DatabaseFactory databaseFactory,
    String path = inMemoryDatabasePath,
  }) {
    return DatabaseHelper._(
      customPath: path,
      customFactory: databaseFactory,
    );
  }

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    _database = await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    final factory = _customFactory;
    if (factory != null) {
      final path = _customPath ?? inMemoryDatabasePath;
      return factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: _dbVersion,
          onConfigure: _onConfigure,
          onCreate: _onCreate,
          singleInstance: false,
        ),
      );
    }

    final dbDir = await getDatabasesPath();
    final path = _customPath ?? p.join(dbDir, _defaultDbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
    );
  }

  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableProducts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        unit TEXT NOT NULL,
        min_stock INTEGER NOT NULL DEFAULT 0 CHECK (min_stock >= 0),
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableStockMutations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        type TEXT NOT NULL CHECK (type IN ('IN', 'OUT')),
        qty INTEGER NOT NULL CHECK (qty > 0),
        note TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL,
        FOREIGN KEY (product_id) REFERENCES $tableProducts (id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_stock_mutations_product_id
      ON $tableStockMutations (product_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_stock_mutations_created_at
      ON $tableStockMutations (created_at DESC, id DESC)
    ''');
  }

  Future<void> close() async {
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _database = null;
  }
}