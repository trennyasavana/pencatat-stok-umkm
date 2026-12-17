import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/product.dart';
import '../../viewmodel/inventory_view_model.dart';
import 'feedback_helpers.dart';

Future<void> showProductFormSheet(
  BuildContext context, {
  Product? product,
}) async {
  final resultMessage = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ProductFormSheet(product: product),
  );

  if (context.mounted && resultMessage != null) {
    showAppSnackBar(context, message: resultMessage);
  }
}

class _ProductFormSheet extends StatefulWidget {
  final Product? product;

  const _ProductFormSheet({this.product});

  @override
  State<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<_ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _unitController;
  late final TextEditingController _minStockController;
  String? _submitError;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.product?.name ?? '');
    _unitController = TextEditingController(text: widget.product?.unit ?? '');
    _minStockController = TextEditingController(
      text: widget.product != null ? '${widget.product!.minStock}' : '0',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _unitController.dispose();
    _minStockController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _submitError = null);

    final vm = context.read<InventoryViewModel>();
    final name = _nameController.text.trim();
    final unit = _unitController.text.trim();
    final minStock = int.parse(_minStockController.text.trim());

    final ok = _isEdit
        ? await vm.updateProduct(
            existing: widget.product!,
            name: name,
            unit: unit,
            minStock: minStock,
          )
        : await vm.addProduct(
            name: name,
            unit: unit,
            minStock: minStock,
          );

    if (!mounted) {
      return;
    }

    if (ok) {
      Navigator.of(context).pop(vm.successMessage);
    } else {
      setState(() {
        _submitError = vm.errorMessage ?? 'Gagal menyimpan data barang.';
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
                _isEdit ? 'Ubah Barang' : 'Tambah Barang',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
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
              TextFormField(
                key: const ValueKey('product_name_field'),
                controller: _nameController,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama Barang',
                  hintText: 'Contoh: Kopi Arabika 250g',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama barang wajib diisi.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey('product_unit_field'),
                      controller: _unitController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Satuan',
                        hintText: 'pcs, kg, pack',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Satuan wajib diisi.';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const ValueKey('product_min_stock_field'),
                      controller: _minStockController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Stok Minimum',
                        hintText: '0',
                      ),
                      validator: (value) {
                        final parsed = int.tryParse((value ?? '').trim());
                        if (parsed == null || parsed < 0) {
                          return 'Minimal 0.';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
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
                      key: const ValueKey('product_save_button'),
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