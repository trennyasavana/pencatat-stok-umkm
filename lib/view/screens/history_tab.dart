import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/stock_mutation.dart';
import '../../viewmodel/inventory_view_model.dart';
import '../widgets/feedback_helpers.dart';
import '../widgets/mutation_form_sheet.dart';
import '../widgets/mutation_tile.dart';

class HistoryTab extends StatelessWidget {
  const HistoryTab({super.key});

  Future<void> _deleteMutation(
    BuildContext context,
    InventoryViewModel vm,
    StockMutation mutation,
  ) async {
    final id = mutation.id;
    if (id == null) {
      return;
    }

    final productName = vm.productNameById(mutation.productId);
    final unit = vm.productUnitById(mutation.productId);

    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Hapus Mutasi?',
      message:
          'Hapus ${mutation.type.label.toLowerCase()} "$productName" sebanyak ${mutation.qty} $unit? Penghapusan ditolak jika membuat stok menjadi negatif.',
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

    if (vm.isLoading && vm.allMutations.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final mutations = vm.filteredMutations;

    return RefreshIndicator(
      onRefresh: vm.loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Semua'),
                selected: vm.mutationFilter == null,
                onSelected: (_) => vm.setMutationFilter(null),
              ),
              ChoiceChip(
                label: const Text('Masuk'),
                selected: vm.mutationFilter == MutationType.inStock,
                onSelected: (_) => vm.setMutationFilter(MutationType.inStock),
              ),
              ChoiceChip(
                label: const Text('Keluar'),
                selected: vm.mutationFilter == MutationType.outStock,
                onSelected: (_) => vm.setMutationFilter(MutationType.outStock),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (mutations.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    const Icon(
                      Icons.swap_vert_rounded,
                      size: 40,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      vm.allMutations.isEmpty
                          ? 'Belum ada riwayat mutasi'
                          : 'Tidak ada mutasi pada filter ini',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Buka salah satu barang di tab Inventaris untuk mencatat stok masuk atau keluar.',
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
            ...mutations.map((mutation) {
              final product = vm.productById(mutation.productId);
              final productName = vm.productNameById(mutation.productId);
              final unit = vm.productUnitById(mutation.productId);

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: MutationTile(
                  mutation: mutation,
                  productName: productName,
                  unit: unit,
                  onEdit: () {
                    if (product == null) {
                      return;
                    }
                    showMutationFormSheet(
                      context,
                      product: product,
                      initialType: mutation.type,
                      existing: mutation,
                    );
                  },
                  onDelete: () => _deleteMutation(context, vm, mutation),
                ),
              );
            }),
        ],
      ),
    );
  }
}