import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/local/database_helper.dart';
import 'data/repositories/sqlite_stock_repository.dart';
import 'data/repositories/stock_repository.dart';
import 'view/screens/main_shell_screen.dart';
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
        home: home ?? const MainShellScreen(),
      ),
    );
  }
}