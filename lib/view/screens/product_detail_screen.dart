import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/product.dart';
import '../../data/models/stock_mutation.dart';
import '../../viewmodel/inventory_view_model.dart';
import '../widgets/feedback_helpers.dart';
import '../widgets/mutation_form_sheet.dart';
import '../widgets/mutation_tile.dart';
import '../widgets/product_form_sheet.dart';

class ProductDetailScreen extends StatelessWidget {
  final int productId;

  const ProductDetailScreen({
    super.key,
    required this.productId,
  });

  Future<void> _deleteProduct(
    BuildContext context,
    InventoryViewModel vm,
    Product product,
  ) async {
    final id = product.id;
    if (id == null) {
      return;
    }

    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Hapus Barang?',
      message:
          'Barang "${product.name}" akan dihapus permanen. Barang yang sudah memiliki riwayat mutasi tidak dapat dihapus.',
    );
    if (!confirmed || !context.mounted) {
      return;
    }

    final ok = await vm.deleteProduct(id);
    if (!context.mounted) {
      return;
    }

    if (ok) {
      final msg = vm.successMessage ?? 'Barang berhasil dihapus.';
      Navigator.of(context).pop();
      showAppSnackBar(context, message: msg);
    } else {
      showAppSnackBar(
        context,
        message: vm.errorMessage ?? 'Barang gagal dihapus.',
        isError: true,
      );
    }
  }

  Future<void> _deleteMutation(
    BuildContext context,
    InventoryViewModel vm,
    StockMutation mutation,
    String unit,
  ) async {
    final id = mutation.id;
    if (id == null) {
      return;
    }

    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Hapus Mutasi?',
      message:
          'Hapus catatan ${mutation.type.label.toLowerCase()} sebanyak ${mutation.qty} $unit? Sistem akan menolak jika membuat stok menjadi negatif.',
    );
    if (!confirmed || !context.mounted) {
      return;
    }

    final ok = await vm.deleteMutation(id);
    if (!context.mounted) {
      return;
    }

    showAppSnackBar(
      context,
      message: ok
          ? (vm.successMessage ?? 'Mutasi berhasil dihapus.')
          : (vm.errorMessage ?? 'Mutasi gagal dihapus.'),
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InventoryViewModel>();
    final product = vm.productById(productId);

    if (product == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Barang')),
        body: const Center(
          child: Text(
            'Barang tidak ditemukan.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final mutations = vm.mutationsForProduct(productId);
    final isLow = product.isLowStock;

    return Scaffold(
      appBar: AppBar(
        title: Text(product.name),
        actions: [
          IconButton(
            tooltip: 'Ubah Barang',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => showProductFormSheet(context, product: product),
          ),
          IconButton(
            tooltip: 'Hapus Barang',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _deleteProduct(context, vm, product),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Stok Terkini',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '${product.currentStock}',
                                  style: TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w700,
                                    color: isLow
                                        ? AppColors.lowStock
                                        : AppColors.textPrimary,
                                    letterSpacing: -0.8,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  product.unit,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isLow
                              ? AppColors.lowStockSoft
                              : AppColors.stockInSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isLow ? 'Stok Menipis' : 'Stok Aman',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color:
                                isLow ? AppColors.lowStock : AppColors.stockIn,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 12),
                  Text(
                    'Batas stok minimum: ${product.minStock} ${product.unit}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.stockIn,
                  ),
                  onPressed: () => showMutationFormSheet(
                    context,
                    product: product,
                    initialType: MutationType.inStock,
                  ),
                  icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                  label: const Text('Stok Masuk'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.stockOut,
                    side: const BorderSide(color: AppColors.stockOut),
                  ),
                  onPressed: () => showMutationFormSheet(
                    context,
                    product: product,
                    initialType: MutationType.outStock,
                  ),
                  icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                  label: const Text('Stok Keluar'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            'Riwayat Mutasi (${mutations.length})',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (mutations.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.history_rounded,
                      size: 32,
                      color: AppColors.textSecondary,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Belum ada riwayat mutasi',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Gunakan tombol Stok Masuk atau Stok Keluar di atas untuk mulai mencatat.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...mutations.map(
              (mutation) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MutationTile(
                  mutation: mutation,
                  unit: product.unit,
                  onEdit: () => showMutationFormSheet(
                    context,
                    product: product,
                    initialType: mutation.type,
                    existing: mutation,
                  ),
                  onDelete: () =>
                      _deleteMutation(context, vm, mutation, product.unit),
                ),
              ),
            ),
        ],
      ),
    );
  }
}