import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/product.dart';
import '../../data/models/stock_mutation.dart';
import '../../viewmodel/inventory_view_model.dart';
import 'feedback_helpers.dart';

Future<void> showMutationFormSheet(
  BuildContext context, {
  required Product product,
  MutationType initialType = MutationType.inStock,
  StockMutation? existing,
}) async {
  final resultMessage = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _MutationFormSheet(
      product: product,
      initialType: existing?.type ?? initialType,
      existing: existing,
    ),
  );

  if (context.mounted && resultMessage != null) {
    showAppSnackBar(context, message: resultMessage);
  }
}

class _MutationFormSheet extends StatefulWidget {
  final Product product;
  final MutationType initialType;
  final StockMutation? existing;

  const _MutationFormSheet({
    required this.product,
    required this.initialType,
    this.existing,
  });

  @override
  State<_MutationFormSheet> createState() => _MutationFormSheetState();
}

class _MutationFormSheetState extends State<_MutationFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late MutationType _selectedType;
  late final TextEditingController _qtyController;
  late final TextEditingController _noteController;
  String? _submitError;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
    _qtyController = TextEditingController(
      text: widget.existing != null ? '${widget.existing!.qty}' : '',
    );
    _noteController = TextEditingController(text: widget.existing?.note ?? '');
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final productId = widget.product.id;
    if (productId == null) {
      return;
    }

    setState(() => _submitError = null);

    final vm = context.read<InventoryViewModel>();
    final qty = int.parse(_qtyController.text.trim());
    final note = _noteController.text.trim();

    final ok = _isEdit
        ? await vm.updateMutation(
            existing: widget.existing!,
            type: _selectedType,
            qty: qty,
            note: note,
          )
        : await vm.addMutation(
            productId: productId,
            type: _selectedType,
            qty: qty,
            note: note,
          );

    if (!mounted) {
      return;
    }

    if (ok) {
      Navigator.of(context).pop(vm.successMessage);
    } else {
      setState(() {
        _submitError = vm.errorMessage ?? 'Gagal menyimpan mutasi stok.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting =
        context.select<InventoryViewModel, bool>((vm) => vm.isSubmitting);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _isEdit ? 'Ubah Mutasi Stok' : 'Catat Mutasi Stok',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.product.name} • Stok saat ini: ${widget.product.currentStock} ${widget.product.unit}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              if (_submitError != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.stockOutSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _submitError!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.stockOut,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: _TypeSelectorButton(
                      label: 'Stok Masuk',
                      icon: Icons.arrow_downward_rounded,
                      selected: _selectedType == MutationType.inStock,
                      activeColor: AppColors.stockIn,
                      activeBackground: AppColors.stockInSoft,
                      onTap: () =>
                          setState(() => _selectedType = MutationType.inStock),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _TypeSelectorButton(
                      label: 'Stok Keluar',
                      icon: Icons.arrow_upward_rounded,
                      selected: _selectedType == MutationType.outStock,
                      activeColor: AppColors.stockOut,
                      activeBackground: AppColors.stockOutSoft,
                      onTap: () =>
                          setState(() => _selectedType = MutationType.outStock),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('mutation_qty_field'),
                controller: _qtyController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Jumlah (${widget.product.unit})',
                  hintText: 'Masukkan jumlah lebih dari 0',
                ),
                validator: (value) {
                  final parsed = int.tryParse((value ?? '').trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Jumlah harus lebih dari 0.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('mutation_note_field'),
                controller: _noteController,
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Catatan (Opsional)',
                  hintText: 'Contoh: Kulakan pagi / Terjual',
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isSubmitting
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('mutation_save_button'),
                      onPressed: isSubmitting ? null : _submit,
                      child: isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Simpan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeSelectorButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final Color activeBackground;
  final VoidCallback onTap;

  const _TypeSelectorButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.activeBackground,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? activeBackground : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? activeColor : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? activeColor : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? activeColor : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}