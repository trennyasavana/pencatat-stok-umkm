import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/local/database_helper.dart';
import 'data/repositories/sqlite_stock_repository.dart';
import 'data/repositories/stock_repository.dart';
import 'viewmodel/inventory_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = SqliteStockRepository(DatabaseHelper.instance);
  runApp(StokUmkmApp(repository: repository));
}

class StokUmkmApp extends StatelessWidget {
  final StockRepository repository;
  final Widget? home;

  const StokUmkmApp({
    super.key,
    required this.repository,
    this.home,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<InventoryViewModel>(
      create: (_) => InventoryViewModel(repository)..loadAll(),
      child: MaterialApp(
        title: 'Pencatat Stok UMKM',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        // TODO(ui): Ganti _CoreReadyPlaceholder dengan MainShellScreen dari branch feat/ui-screens.
        home: home ?? const _CoreReadyPlaceholder(),
      ),
    );
  }
}

class _CoreReadyPlaceholder extends StatelessWidget {
  const _CoreReadyPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pencatat Stok UMKM')),
      body: Consumer<InventoryViewModel>(
        builder: (context, vm, _) {
          if (vm.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (vm.loadError != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  vm.loadError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.stockOut),
                ),
              ),
            );
          }
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.inventory_2_outlined,
                    size: 48,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Database SQLite & Provider siap digunakan',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Total barang tersimpan: ${vm.totalProductsCount}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}